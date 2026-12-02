package de.nexart.nexart_cook

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.Log
import kotlin.concurrent.thread

/**
 * Receives a recipe or week file that another app (a messenger, the file manager) opens or shares
 * with neXart cook. The content is copied into the cache while this activity holds the read
 * permission, then the main activity (the running one, if any) is brought to the front and shows
 * a preview. Nothing is imported without the user's confirmation.
 */
class ShareReceiverActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val uri = sharedUri(intent)
        // Only content URIs: a file path could point anywhere, including into our own data.
        if (savedInstanceState != null || uri == null || uri.scheme != "content") {
            finish()
            return
        }
        thread(name = "nexart-incoming") {
            try {
                IncomingFiles.store(applicationContext, uri)
            } catch (e: Exception) {
                Log.w("nexartIncoming", "Cannot read shared file", e)
                IncomingFiles.markFailed()
            }
            runOnUiThread {
                startActivity(
                    Intent(this, MainActivity::class.java).addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP,
                    ),
                )
                finish()
            }
        }
    }

    private fun sharedUri(intent: Intent): Uri? = when (intent.action) {
        Intent.ACTION_VIEW -> intent.data
        Intent.ACTION_SEND ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }

        else -> null
    }
}
