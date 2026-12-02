package de.nexart.nexart_cook

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.FileNotFoundException
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

/**
 * Access to a folder the user picked, for the automatic local backup. Uses the Storage Access
 * Framework only: no storage permission, and the app can only see the chosen folder.
 *
 * MethodChannel `de.nexart.nexart_cook/folder`:
 *
 *  - `pick` -> { uri, name } or null if cancelled. Persists read/write access.
 *  - `list` { folder } -> [ { id, name, size } ] (files only).
 *  - `write` { folder, name, bytes } creates a new file.
 *  - `read` { folder, id } -> bytes (limited to [MAX_READ_BYTES]).
 *  - `delete` { folder, id }
 *  - `release` { folder } gives the persisted access back.
 *
 * Errors: `unavailable` (folder gone or access revoked), `failed` (anything else).
 */
class FolderChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "nexart-folder").apply { isDaemon = true }
    }
    private val resolver get() = activity.applicationContext.contentResolver

    private var pendingPick: MethodChannel.Result? = null

    @Volatile
    private var disposed = false

    fun register() {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        disposed = true
        channel.setMethodCallHandler(null)
        pendingPick = null
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "pick") {
            pick(result)
            return
        }
        val folder = call.argument<String>("folder")
        if (folder.isNullOrBlank()) {
            result.error(ERROR_FAILED, "Missing argument 'folder'", null)
            return
        }
        val tree = Uri.parse(folder)
        when (call.method) {
            "list" -> runInBackground(result) { list(tree) }
            "write" -> {
                val name = call.argument<String>("name")
                val bytes = call.argument<ByteArray>("bytes")
                if (name.isNullOrBlank() || bytes == null) {
                    result.error(ERROR_FAILED, "Missing argument 'name' or 'bytes'", null)
                } else {
                    runInBackground(result) { write(tree, name, bytes) }
                }
            }

            "read", "delete" -> {
                val id = call.argument<String>("id")
                if (id.isNullOrBlank()) {
                    result.error(ERROR_FAILED, "Missing argument 'id'", null)
                } else if (call.method == "read") {
                    runInBackground(result) { read(tree, id) }
                } else {
                    runInBackground(result) { delete(tree, id) }
                }
            }

            "release" -> runInBackground(result) { release(tree) }
            else -> result.notImplemented()
        }
    }

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error(ERROR_FAILED, "Folder picker is already open", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
        )
        pendingPick = result
        try {
            activity.startActivityForResult(intent, REQUEST_PICK)
        } catch (e: ActivityNotFoundException) {
            pendingPick = null
            result.error(ERROR_UNAVAILABLE, "No folder picker on this device", null)
        }
    }

    /** Returns true if the result belonged to this channel. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK) return false
        val result = pendingPick ?: return true
        pendingPick = null
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null)
            return true
        }
        runInBackground(result) {
            resolver.takePersistableUriPermission(
                tree,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
            mapOf("uri" to tree.toString(), "name" to displayName(tree))
        }
        return true
    }

    private fun root(tree: Uri): Uri = DocumentsContract.buildDocumentUriUsingTree(
        tree,
        DocumentsContract.getTreeDocumentId(tree),
    )

    private fun displayName(tree: Uri): String {
        resolver.query(
            root(tree),
            arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
            null,
            null,
            null,
        )?.use { if (it.moveToFirst()) return it.getString(0) }
        return DocumentsContract.getTreeDocumentId(tree)
    }

    private fun list(tree: Uri): List<Map<String, Any>> {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(
            tree,
            DocumentsContract.getTreeDocumentId(tree),
        )
        val cursor = resolver.query(
            children,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                DocumentsContract.Document.COLUMN_SIZE,
                DocumentsContract.Document.COLUMN_MIME_TYPE,
            ),
            null,
            null,
            null,
        ) ?: throw FileNotFoundException("Folder cannot be read")
        val files = ArrayList<Map<String, Any>>()
        cursor.use {
            while (it.moveToNext()) {
                if (it.getString(3) == DocumentsContract.Document.MIME_TYPE_DIR) continue
                files.add(
                    mapOf(
                        "id" to it.getString(0),
                        "name" to it.getString(1),
                        "size" to it.getLong(2),
                    ),
                )
            }
        }
        return files
    }

    private fun write(tree: Uri, name: String, bytes: ByteArray): Any? {
        // "application/octet-stream" keeps the name as given (no appended extension).
        val file = DocumentsContract.createDocument(
            resolver,
            root(tree),
            "application/octet-stream",
            name,
        ) ?: throw IOException("File cannot be created")
        try {
            val stream = resolver.openOutputStream(file, "wt")
                ?: throw IOException("File cannot be opened")
            stream.use { it.write(bytes) }
        } catch (e: Exception) {
            // Never leave a half written backup behind.
            runCatching { DocumentsContract.deleteDocument(resolver, file) }
            throw e
        }
        return null
    }

    private fun read(tree: Uri, id: String): ByteArray {
        val file = DocumentsContract.buildDocumentUriUsingTree(tree, id)
        val stream = resolver.openInputStream(file) ?: throw FileNotFoundException(id)
        stream.use { input ->
            val buffer = java.io.ByteArrayOutputStream()
            val chunk = ByteArray(64 * 1024)
            while (true) {
                val count = input.read(chunk)
                if (count < 0) break
                buffer.write(chunk, 0, count)
                if (buffer.size() > MAX_READ_BYTES) throw IOException("File too large")
            }
            return buffer.toByteArray()
        }
    }

    private fun delete(tree: Uri, id: String): Any? {
        DocumentsContract.deleteDocument(
            resolver,
            DocumentsContract.buildDocumentUriUsingTree(tree, id),
        )
        return null
    }

    private fun release(tree: Uri): Any? {
        resolver.releasePersistableUriPermission(
            tree,
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        )
        return null
    }

    private fun runInBackground(result: MethodChannel.Result, work: () -> Any?) {
        try {
            executor.execute {
                try {
                    val value = work()
                    reply { result.success(value) }
                } catch (e: SecurityException) {
                    reply { result.error(ERROR_UNAVAILABLE, e.message, null) }
                } catch (e: FileNotFoundException) {
                    reply { result.error(ERROR_UNAVAILABLE, e.message, null) }
                } catch (e: IllegalArgumentException) {
                    // Thrown by document providers for folders that no longer exist.
                    reply { result.error(ERROR_UNAVAILABLE, e.message, null) }
                } catch (e: Exception) {
                    Log.w(TAG, "Folder access failed", e)
                    reply { result.error(ERROR_FAILED, e.message, null) }
                }
            }
        } catch (e: RejectedExecutionException) {
            result.error(ERROR_FAILED, "Folder access is shutting down", null)
        }
    }

    private fun reply(action: () -> Unit) {
        mainHandler.post { if (!disposed) action() }
    }

    private companion object {
        const val CHANNEL_NAME = "de.nexart.nexart_cook/folder"
        const val TAG = "nexartFolder"
        const val ERROR_UNAVAILABLE = "unavailable"
        const val ERROR_FAILED = "failed"
        const val REQUEST_PICK = 4711
        const val MAX_READ_BYTES = 200 * 1024 * 1024
    }
}
