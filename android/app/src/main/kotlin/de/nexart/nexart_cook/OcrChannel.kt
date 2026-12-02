package de.nexart.nexart_cook

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.googlecode.tesseract.android.TessBaseAPI
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/**
 * Offline OCR for the recipe scanner, backed by the vendored Tesseract4Android AAR
 * (`android/app/libs/tesseract4android-release.aar`) and the `tessdata_fast` models that
 * ship as Flutter assets (`assets/tessdata/<lang>.traineddata`).
 *
 * MethodChannel `de.nexart.nexart_cook/ocr`:
 *
 *  - `isAvailable` -> Boolean. `true` if the Tesseract native libraries can be loaded.
 *  - `recognize` { imagePath: String, language: "deu" | "eng" | "deu+eng" } -> String.
 *    `imagePath` must point to an already downscaled JPEG/PNG file (e.g. in the cache dir).
 *    Errors: `file_not_found` (image missing) and `ocr_failed` (anything else).
 *
 * All heavy work happens on a single background thread; replies are posted to the main thread.
 * A fresh [TessBaseAPI] instance is created for every `recognize` call and always recycled.
 * No network access is involved.
 */
class OcrChannel(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "nexart-ocr").apply { isDaemon = true }
    }

    @Volatile
    private var disposed = false

    // Only touched from the OCR thread.
    private var tesseractAvailable: Boolean? = null
    private val verifiedModels = HashSet<String>()

    fun register() {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        disposed = true
        channel.setMethodCallHandler(null)
        // Lets a running recognition finish (it cannot be interrupted) but accepts no new work.
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> runInBackground(result) { probeTesseract() }

            "recognize" -> {
                val imagePath = stringArgument(call, "imagePath")
                val language = stringArgument(call, "language")
                if (imagePath.isNullOrBlank() || language.isNullOrBlank()) {
                    result.error(
                        ERROR_OCR_FAILED,
                        "Invalid arguments: 'imagePath' and 'language' must be non-empty strings",
                        null,
                    )
                } else {
                    runInBackground(result) { recognize(imagePath, language) }
                }
            }

            else -> result.notImplemented()
        }
    }

    // ---------------------------------------------------------------------------------------
    // Threading
    // ---------------------------------------------------------------------------------------

    private fun runInBackground(result: MethodChannel.Result, work: () -> Any) {
        try {
            executor.execute {
                var value: Any? = null
                var failure: Throwable? = null
                try {
                    value = work()
                } catch (t: Throwable) {
                    // Throwable on purpose: UnsatisfiedLinkError, OutOfMemoryError, ...
                    failure = t
                }
                val finalValue = value
                val finalFailure = failure
                mainHandler.post {
                    if (disposed) return@post
                    if (finalFailure == null) {
                        result.success(finalValue)
                    } else {
                        Log.w(TAG, "OCR call failed", finalFailure)
                        if (finalFailure is OcrFailure) {
                            result.error(finalFailure.code, finalFailure.message, null)
                        } else {
                            result.error(
                                ERROR_OCR_FAILED,
                                finalFailure.message ?: finalFailure.javaClass.simpleName,
                                null,
                            )
                        }
                    }
                }
            }
        } catch (e: RejectedExecutionException) {
            result.error(ERROR_OCR_FAILED, "OCR is shutting down", null)
        }
    }

    private fun stringArgument(call: MethodCall, key: String): String? =
        try {
            call.argument<String>(key)
        } catch (e: ClassCastException) {
            null
        }

    // ---------------------------------------------------------------------------------------
    // OCR (runs on the OCR thread)
    // ---------------------------------------------------------------------------------------

    /** Loads the native libraries by creating (and immediately recycling) a Tesseract instance. */
    private fun probeTesseract(): Boolean {
        tesseractAvailable?.let { return it }
        val available = try {
            TessBaseAPI().recycle()
            true
        } catch (t: Throwable) {
            // UnsatisfiedLinkError / ExceptionInInitializerError / NoClassDefFoundError / ...
            Log.w(TAG, "Tesseract is not available", t)
            false
        }
        tesseractAvailable = available
        return available
    }

    private fun recognize(imagePath: String, language: String): String {
        val languages = parseLanguages(language)

        val image = File(imagePath)
        if (!image.isFile || !image.canRead()) {
            throw OcrFailure(ERROR_FILE_NOT_FOUND, "Image file not found or not readable: $imagePath")
        }

        // TessBaseAPI.init expects the PARENT directory of the "tessdata" folder.
        val dataRoot = ensureTessdata(languages)
        val languageSpec = languages.joinToString("+")

        val api = TessBaseAPI()
        try {
            if (!api.init(dataRoot.absolutePath, languageSpec)) {
                throw OcrFailure(ERROR_OCR_FAILED, "Tesseract could not be initialised for '$languageSpec'")
            }
            api.setPageSegMode(TessBaseAPI.PageSegMode.PSM_AUTO)
            api.setVariable("preserve_interword_spaces", "1")
            api.setImage(image)
            return api.getUTF8Text() ?: ""
        } finally {
            api.recycle()
        }
    }

    private fun parseLanguages(language: String): List<String> {
        val parts = language.split('+').map { it.trim() }.filter { it.isNotEmpty() }
        if (parts.isEmpty()) {
            throw OcrFailure(ERROR_OCR_FAILED, "Invalid language: '$language'")
        }
        for (part in parts) {
            if (part !in SUPPORTED_LANGUAGES) {
                throw OcrFailure(
                    ERROR_OCR_FAILED,
                    "Unsupported OCR language '$part' (supported: ${SUPPORTED_LANGUAGES.joinToString(", ")})",
                )
            }
        }
        return parts.distinct()
    }

    // ---------------------------------------------------------------------------------------
    // tessdata: Flutter assets -> <filesDir>/tessdata/
    // ---------------------------------------------------------------------------------------

    /**
     * Makes sure `<filesDir>/tessdata/<lang>.traineddata` exists for every requested language and
     * returns `<filesDir>`. A model is (re-)copied from the Flutter assets only when it is missing
     * or its size differs from the bundled asset. The copy goes through a temporary file and an
     * atomic rename, so an interrupted copy never leaves a truncated model behind. Models that were
     * verified once are not checked again during the lifetime of the process.
     */
    private fun ensureTessdata(languages: List<String>): File {
        val root = context.filesDir
        val tessdataDir = File(root, TESSDATA_DIR)
        if (!tessdataDir.isDirectory && !tessdataDir.mkdirs() && !tessdataDir.isDirectory) {
            throw IOException("Cannot create directory ${tessdataDir.path}")
        }

        val flutterLoader = FlutterInjector.instance().flutterLoader()
        for (language in languages) {
            if (language in verifiedModels) {
                continue
            }
            val fileName = "$language.traineddata"
            val assetKey = flutterLoader.getLookupKeyForAsset("$ASSET_DIR/$fileName")
            val target = File(tessdataDir, fileName)
            val assetSize = assetLength(assetKey)
            if (!(target.isFile && target.length() == assetSize)) {
                copyAssetAtomically(assetKey, target, assetSize)
            }
            verifiedModels.add(language)
        }
        return root
    }

    /**
     * Exact (uncompressed) size of an asset, counted by streaming it. `InputStream.available()` is
     * deliberately not trusted here: assets are stored compressed in the APK.
     */
    private fun assetLength(assetKey: String): Long {
        context.assets.open(assetKey).use { input ->
            var total = 0L
            val buffer = ByteArray(COPY_BUFFER_SIZE)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                total += read
            }
            return total
        }
    }

    private fun copyAssetAtomically(assetKey: String, target: File, expectedSize: Long) {
        val temp = File(target.parentFile, target.name + ".tmp")
        var moved = false
        try {
            context.assets.open(assetKey).use { input ->
                FileOutputStream(temp).use { output ->
                    input.copyTo(output, COPY_BUFFER_SIZE)
                    output.flush()
                    output.fd.sync()
                }
            }
            if (temp.length() == 0L || temp.length() != expectedSize) {
                throw IOException("Incomplete copy of $assetKey (${temp.length()} of $expectedSize bytes)")
            }
            // rename(2) replaces an existing target atomically on the same file system.
            if (!temp.renameTo(target)) {
                throw IOException("Cannot move ${temp.name} to ${target.name}")
            }
            moved = true
        } finally {
            if (!moved) {
                temp.delete()
            }
        }
    }

    /** Failure with a specific MethodChannel error code. */
    private class OcrFailure(val code: String, message: String) : Exception(message)

    companion object {
        const val CHANNEL_NAME = "de.nexart.nexart_cook/ocr"

        private const val TAG = "OcrChannel"
        private const val ERROR_OCR_FAILED = "ocr_failed"
        private const val ERROR_FILE_NOT_FOUND = "file_not_found"

        private const val TESSDATA_DIR = "tessdata"
        private const val ASSET_DIR = "assets/tessdata"
        private const val COPY_BUFFER_SIZE = 64 * 1024

        // Models bundled in assets/tessdata/ (tessdata_fast).
        private val SUPPORTED_LANGUAGES = setOf("deu", "eng")
    }
}
