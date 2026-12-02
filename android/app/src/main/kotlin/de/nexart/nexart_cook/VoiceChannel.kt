package de.nexart.nexart_cook

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Voice commands in cooking mode with Android's **on-device** recognizer only (Android 12+).
 * The cloud recognizer is never used, so no audio leaves the phone.
 *
 * MethodChannel `de.nexart.nexart_cook/voice`:
 *  - `isAvailable` -> Boolean
 *  - `requestPermission` -> Boolean (asks for the microphone if needed)
 *  - `start` { language } listens until `stop`, restarting after every utterance
 *  - `stop`
 * Calls to Flutter: `heard` [candidates], `stopped` "unsupported" | "permission" |
 * "language" | "failed".
 */
class VoiceChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val main = Handler(Looper.getMainLooper())
    private var recognizer: SpeechRecognizer? = null
    private var wanted = false
    private var language = "de-DE"
    private var failures = 0
    private var downloadRequested = false
    private var pendingPermission: MethodChannel.Result? = null
    private val restart = Runnable { listen() }

    fun register() {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        release()
        pendingPermission = null
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(isAvailable())
            "requestPermission" -> requestPermission(result)
            "start" -> {
                language = call.argument<String>("language") ?: "de-DE"
                start()
                result.success(null)
            }

            "stop" -> {
                release()
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun isAvailable(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            SpeechRecognizer.isOnDeviceRecognitionAvailable(activity)

    private fun granted(): Boolean =
        activity.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED

    private fun requestPermission(result: MethodChannel.Result) {
        if (granted()) {
            result.success(true)
            return
        }
        if (pendingPermission != null) {
            result.success(false)
            return
        }
        pendingPermission = result
        activity.requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQUEST_PERMISSION)
    }

    /** Returns true if the result belonged to this channel. */
    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQUEST_PERMISSION) return false
        pendingPermission?.success(
            grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED,
        )
        pendingPermission = null
        return true
    }

    private fun start() {
        release()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || !isAvailable()) {
            stopped("unsupported")
            return
        }
        if (!granted()) {
            stopped("permission")
            return
        }
        wanted = true
        failures = 0
        listen()
    }

    private fun intent(): Intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        .putExtra(
            RecognizerIntent.EXTRA_LANGUAGE_MODEL,
            RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
        )
        .putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
        .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
        .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)

    private fun listen() {
        if (!wanted || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        try {
            val current = recognizer
                ?: SpeechRecognizer.createOnDeviceSpeechRecognizer(activity).also {
                    it.setRecognitionListener(listener)
                    recognizer = it
                }
            current.startListening(intent())
        } catch (e: Exception) {
            Log.w(TAG, "Cannot listen", e)
            fail()
        }
    }

    private fun again(delayMillis: Long) {
        main.removeCallbacks(restart)
        if (wanted) main.postDelayed(restart, delayMillis)
    }

    /** A fresh recognizer after errors; gives up after a few in a row. */
    private fun fail() {
        recognizer?.destroy()
        recognizer = null
        if (++failures >= MAX_FAILURES) {
            release()
            stopped("failed")
        } else {
            again(1000)
        }
    }

    private fun release() {
        wanted = false
        main.removeCallbacks(restart)
        recognizer?.destroy()
        recognizer = null
    }

    private fun stopped(reason: String) {
        main.post { channel.invokeMethod("stopped", reason) }
    }

    private val listener = object : RecognitionListener {
        override fun onResults(results: Bundle?) {
            failures = 0
            val heard = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
            if (wanted && !heard.isNullOrEmpty()) channel.invokeMethod("heard", heard)
            again(150)
        }

        override fun onError(error: Int) {
            Log.d(TAG, "Recognizer error $error")
            if (!wanted) return
            when (error) {
                SpeechRecognizer.ERROR_NO_MATCH,
                SpeechRecognizer.ERROR_SPEECH_TIMEOUT,
                -> again(150)

                SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> {
                    release()
                    stopped("permission")
                }

                // ERROR_LANGUAGE_NOT_SUPPORTED / ERROR_LANGUAGE_UNAVAILABLE (API 31+)
                12, 13 -> {
                    wanted = false
                    main.removeCallbacks(restart)
                    // Android asks the user before downloading. The recognizer stays alive until
                    // the next start so the request is not dropped.
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !downloadRequested) {
                        downloadRequested = true
                        runCatching { recognizer?.triggerModelDownload(intent()) }
                    }
                    stopped("language")
                }

                else -> fail()
            }
        }

        override fun onReadyForSpeech(params: Bundle?) = Unit
        override fun onBeginningOfSpeech() = Unit
        override fun onRmsChanged(rmsdB: Float) = Unit
        override fun onBufferReceived(buffer: ByteArray?) = Unit
        override fun onEndOfSpeech() = Unit
        override fun onPartialResults(partialResults: Bundle?) = Unit
        override fun onEvent(eventType: Int, params: Bundle?) = Unit
    }

    private companion object {
        const val CHANNEL_NAME = "de.nexart.nexart_cook/voice"
        const val TAG = "nexartVoice"
        const val REQUEST_PERMISSION = 4712
        const val MAX_FAILURES = 6
    }
}
