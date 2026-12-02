package de.nexart.nexart_cook

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var ocrChannel: OcrChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Registers the Flutter plugins (GeneratedPluginRegistrant).
        super.configureFlutterEngine(flutterEngine)

        // Offline OCR (Tesseract) channel, see OcrChannel.kt.
        ocrChannel?.dispose()
        ocrChannel = OcrChannel(
            applicationContext,
            flutterEngine.dartExecutor.binaryMessenger,
        ).also { it.register() }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ocrChannel?.dispose()
        ocrChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
