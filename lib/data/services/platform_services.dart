import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Eine vom Benutzer gewählte Datei (Inhalt bereits gelesen).
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

enum ImageSourceKind { camera, gallery }

/// Auswahl von Dateien und Bildern (Systemdialoge).
abstract interface class FileService {
  /// Dateiauswahl. [extensions] ohne Punkt (z. B. `['pdf']`); `null` = alle.
  Future<PickedFile?> pickFile({List<String>? extensions});

  Future<PickedFile?> pickImage(ImageSourceKind source);
}

/// Teilen von Dateien/Text über die Android-Freigabe.
abstract interface class ShareService {
  Future<void> shareFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? subject,
    String? text,
  });

  Future<void> shareText(String text, {String? subject});
}

class PlatformFileService implements FileService {
  PlatformFileService({this.maxBytes = 60 * 1024 * 1024});

  /// Meldungstext der Ausnahme bei zu großen Dateien (für die Fehlertexte).
  static const String fileTooLargeMessage = 'file too large';

  /// Schutz vor versehentlich riesigen Dateien.
  final int maxBytes;

  @override
  Future<PickedFile?> pickFile({List<String>? extensions}) async {
    final file = await FilePicker.pickFile(
      type: extensions == null ? FileType.any : FileType.custom,
      allowedExtensions: extensions,
    );
    if (file == null) return null;
    final length = await file.length();
    if (length != null && length > maxBytes) {
      throw const FileSystemException(fileTooLargeMessage);
    }
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }

  @override
  Future<PickedFile?> pickImage(ImageSourceKind source) async {
    final picked = await ImagePicker().pickImage(
      source: source == ImageSourceKind.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      maxWidth: 2400,
      maxHeight: 2400,
      imageQuality: 92,
    );
    if (picked == null) return null;
    return PickedFile(name: picked.name, bytes: await picked.readAsBytes());
  }
}

class PlatformShareService implements ShareService {
  @override
  Future<void> shareFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? subject,
    String? text,
  }) async {
    final dir = Directory(
      p.join((await getTemporaryDirectory()).path, 'share'),
    );
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: mimeType, name: fileName)],
        subject: subject,
        text: text,
        fileNameOverrides: <String>[fileName],
      ),
    );
  }

  @override
  Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}
