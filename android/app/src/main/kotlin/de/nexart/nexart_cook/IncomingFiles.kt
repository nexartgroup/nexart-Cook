package de.nexart.nexart_cook

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * A recipe or week file another app opened with neXart cook. [ShareReceiverActivity] copies it
 * into the cache; Flutter fetches it once through `de.nexart.nexart_cook/incoming`:
 *
 *  - `take` -> null if nothing arrived, { bytes } for a file, { failed: true } if it could not
 *    be read.
 */
object IncomingFiles {
    private const val MAX_BYTES = 60L * 1024 * 1024
    private const val CHANNEL_NAME = "de.nexart.nexart_cook/incoming"

    @Volatile
    private var failed = false

    private fun target(context: Context) = File(context.cacheDir, "incoming/shared.bin")

    /** Copies the content of [uri]. Call off the main thread while the permission is held. */
    @Synchronized
    fun store(context: Context, uri: Uri) {
        val file = target(context)
        file.parentFile?.mkdirs()
        file.delete()
        val temp = File(file.path + ".tmp")
        try {
            val stream = context.contentResolver.openInputStream(uri)
                ?: throw IOException("Cannot open shared file")
            stream.use { input ->
                temp.outputStream().use { output ->
                    val chunk = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val count = input.read(chunk)
                        if (count < 0) break
                        total += count
                        if (total > MAX_BYTES) throw IOException("Shared file too large")
                        output.write(chunk, 0, count)
                    }
                }
            }
            if (!temp.renameTo(file)) throw IOException("Cannot keep shared file")
        } finally {
            temp.delete()
        }
    }

    fun markFailed() {
        failed = true
    }

    @Synchronized
    private fun take(context: Context): Map<String, Any>? {
        if (failed) {
            failed = false
            return mapOf("failed" to true)
        }
        val file = target(context)
        if (!file.exists()) return null
        return try {
            mapOf("bytes" to file.readBytes())
        } catch (e: IOException) {
            mapOf("failed" to true)
        } finally {
            file.delete()
        }
    }

    /** Registers the channel; returns a function that removes it again. */
    fun register(context: Context, messenger: BinaryMessenger): () -> Unit {
        val channel = MethodChannel(messenger, CHANNEL_NAME)
        val executor: ExecutorService = Executors.newSingleThreadExecutor()
        val main = Handler(Looper.getMainLooper())
        val app = context.applicationContext
        channel.setMethodCallHandler { call, result ->
            if (call.method != "take") {
                result.notImplemented()
            } else {
                executor.execute {
                    val value = take(app)
                    main.post { result.success(value) }
                }
            }
        }
        return {
            channel.setMethodCallHandler(null)
            executor.shutdown()
        }
    }
}
