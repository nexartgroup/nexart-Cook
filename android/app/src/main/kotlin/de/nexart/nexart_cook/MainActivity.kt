package de.nexart.nexart_cook

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var ocrChannel: OcrChannel? = null
    private var folderChannel: FolderChannel? = null
    private var removeIncomingChannel: (() -> Unit)? = null
    private var voiceChannel: VoiceChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Registers the Flutter plugins (GeneratedPluginRegistrant).
        super.configureFlutterEngine(flutterEngine)

        // Offline OCR (Tesseract) channel, see OcrChannel.kt.
        ocrChannel?.dispose()
        ocrChannel = OcrChannel(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        ).also { it.register() }

        // Folder access for the automatic backup, see FolderChannel.kt.
        folderChannel?.dispose()
        folderChannel = FolderChannel(this, flutterEngine.dartExecutor.binaryMessenger)
            .also { it.register() }

        // Files other apps open with neXart cook, see IncomingFiles.kt.
        removeIncomingChannel?.invoke()
        removeIncomingChannel =
            IncomingFiles.register(this, flutterEngine.dartExecutor.binaryMessenger)

        // Voice commands in cooking mode, see VoiceChannel.kt.
        voiceChannel?.dispose()
        voiceChannel = VoiceChannel(this, flutterEngine.dartExecutor.binaryMessenger)
            .also { it.register() }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ocrChannel?.dispose()
        ocrChannel = null
        folderChannel?.dispose()
        folderChannel = null
        removeIncomingChannel?.invoke()
        removeIncomingChannel = null
        voiceChannel?.dispose()
        voiceChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (voiceChannel?.onPermissionResult(requestCode, grantResults) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (folderChannel?.onActivityResult(requestCode, resultCode, data) == true) return
        // Everything else belongs to the plugins (file and image pickers).
        super.onActivityResult(requestCode, resultCode, data)
    }
}
