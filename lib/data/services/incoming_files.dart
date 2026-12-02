import 'package:flutter/services.dart';

/// Eine Datei, die eine andere App mit neXart cook geöffnet hat.
class IncomingFile {
  const IncomingFile(this.bytes);

  /// `null`, wenn sie sich nicht lesen ließ.
  final Uint8List? bytes;
}

abstract interface class IncomingFiles {
  /// Holt die angekommene Datei ab (nur einmal); `null`, wenn keine da ist.
  Future<IncomingFile?> take();
}

/// Abholen über `IncomingFiles.kt`.
class MethodChannelIncomingFiles implements IncomingFiles {
  const MethodChannelIncomingFiles();

  static const MethodChannel _channel = MethodChannel(
    'de.nexart.nexart_cook/incoming',
  );

  @override
  Future<IncomingFile?> take() async {
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>('take');
      if (result == null) return null;
      final bytes = result['bytes'];
      return IncomingFile(bytes is Uint8List ? bytes : null);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
