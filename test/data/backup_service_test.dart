import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexart_cook/core/background.dart';
import 'package:nexart_cook/data/images/image_processing.dart';
import 'package:nexart_cook/data/images/image_store.dart';
import 'package:nexart_cook/data/memory/in_memory_store.dart';
import 'package:nexart_cook/data/services/backup_service.dart';
import 'package:nexart_cook/domain/backup/backup_codec.dart';
import 'package:nexart_cook/domain/backup/backup_exception.dart';

import '../support/builders.dart';

void main() {
  late InMemoryStore store;
  late MemoryImageStore images;
  late BackupService service;

  setUp(() async {
    store = InMemoryStore();
    images = MemoryImageStore();
    service = BackupService(
      store: store.data,
      images: images,
      runner: inlineRunner,
      now: () => testNow,
    );
    final data = sampleBackupData();
    await store.data.replaceAll(data);
    for (final image in data.images) {
      await images.writeRaw(image.id, image.bytes);
    }
  });

  test(
    'Backup als GZip (Standard) enthält Daten und Bilder und wird erkannt',
    () async {
      final file = await service.createBackup();
      expect(file.fileName, 'nexartcook-backup.json.gz');
      expect(file.container, BackupContainer.gzip);
      expect(file.summary['recipes'], 2);
      expect(file.summary['images'], 2);
      expect(service.detect(file.bytes), BackupContainer.gzip);
      final data = await service.readBackup(file.bytes);
      expect(data.recipes, hasLength(2));
      expect(
        data.images.map((i) => i.id),
        unorderedEquals(<String>['img-r1', 'img-p1']),
      );
    },
  );

  test('Backup als lesbares JSON', () async {
    final file = await service.createBackup(compress: false);
    expect(file.fileName, 'nexartcook-backup.json');
    expect(file.mimeType, 'application/json');
    expect(String.fromCharCodes(file.bytes.take(1)), '{');
    expect((await service.readBackup(file.bytes)).persons, hasLength(2));
  });

  test(
    'Backup ohne Bilder enthält keine Bilddaten und keine Bildverweise',
    () async {
      final file = await service.createBackup(includeImages: false);
      final data = await service.readBackup(file.bytes);
      expect(data.images, isEmpty);
      expect(data.recipes.every((r) => r.imageId == null), isTrue);
      expect(file.summary['images'], 0);
    },
  );

  test(
    'Verschlüsseltes Backup: Dateiname, Magic Bytes, falsches Passwort, richtiges Passwort',
    () async {
      final file = await service.createBackup(password: 'geheim-1234');
      expect(file.fileName, 'nexartcook-backup.json.gz.enc');
      expect(file.bytes.sublist(0, 3), <int>[0x45, 0x4E, 0x43]);
      expect(service.detect(file.bytes), BackupContainer.encrypted);

      await expectLater(
        service.readBackup(file.bytes),
        throwsA(
          isA<BackupException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.passwordRequired,
          ),
        ),
      );
      await expectLater(
        service.readBackup(file.bytes, password: 'falsch'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.wrongPassword,
          ),
        ),
      );
      final data = await service.readBackup(
        file.bytes,
        password: 'geheim-1234',
      );
      expect(data.recipes, hasLength(2));
    },
  );

  test(
    'Wiederherstellung auf einem frischen Gerät stellt Daten und Bilder wieder her',
    () async {
      final file = await service.createBackup(password: 'pw');

      final newStore = InMemoryStore();
      final newImages = MemoryImageStore();
      final newService = BackupService(
        store: newStore.data,
        images: newImages,
        runner: inlineRunner,
      );
      final data = await newService.readBackup(file.bytes, password: 'pw');
      await newService.restore(data);

      expect(
        (await newStore.recipes.loadAll()).map((r) => r.id),
        unorderedEquals(<String>['r-pasta', 'pizza']),
      );
      expect(await newImages.readBytes('img-r1'), isNotNull);
      expect((await newImages.readBytes('img-p1'))!.length, 5);
      expect((await newStore.settings.loadAll())['themeMode'], 'dark');
    },
  );

  test(
    'Wiederherstellung entfernt Bilder, die das Backup nicht referenziert',
    () async {
      await images.writeRaw('stale', Uint8List.fromList(<int>[9]));
      final file = await service.createBackup();
      final data = await service.readBackup(file.bytes);
      await service.restore(data);
      expect(await images.readBytes('stale'), isNull);
      expect(await images.readBytes('img-r1'), isNotNull);
    },
  );

  test(
    'Fehlgeschlagene Wiederherstellung verändert den Bestand nicht',
    () async {
      final file = await service.createBackup();
      final data = await service.readBackup(file.bytes);
      store.failWith = StateError('Platte voll');
      await expectLater(service.restore(data), throwsA(isA<StateError>()));
      store.failWith = null;
      expect((await store.recipes.loadAll()), hasLength(2));
    },
  );

  test('Kein Backup: Müll, leere Datei', () async {
    await expectLater(
      service.readBackup(Uint8List.fromList(<int>[1, 2, 3, 4])),
      throwsA(
        isA<BackupException>().having(
          (e) => e.code,
          'code',
          BackupErrorCode.notABackup,
        ),
      ),
    );
    await expectLater(
      service.readBackup(Uint8List(0)),
      throwsA(isA<BackupException>()),
    );
  });

  group('Bildaufbereitung', () {
    Uint8List png(int w, int h) {
      final image = img.Image(width: w, height: h);
      img.fill(image, color: img.ColorRgb8(200, 60, 40));
      return Uint8List.fromList(img.encodePng(image));
    }

    test('verkleinert große Bilder auf die längste Seite und liefert JPEG', () {
      final result = processImageSync(
        ImageProcessingRequest(png(3000, 1500), maxSide: 1000),
      );
      expect(result.width, 1000);
      expect(result.height, 500);
      expect(result.bytes[0], 0xFF);
      expect(result.bytes[1], 0xD8);
    });

    test(
      'Hochformat wird über die Höhe begrenzt, kleine Bilder bleiben unverändert',
      () {
        final tall = processImageSync(
          ImageProcessingRequest(png(600, 1800), maxSide: 900),
        );
        expect(tall.height, 900);
        expect(tall.width, 300);
        final small = processImageSync(
          ImageProcessingRequest(png(200, 100), maxSide: 900),
        );
        expect(small.width, 200);
      },
    );

    test(
      'Ungültige Bilddaten ergeben einen Speicherfehler statt eines Absturzes',
      () {
        expect(
          () => processImageSync(
            ImageProcessingRequest(Uint8List.fromList(<int>[1, 2, 3])),
          ),
          throwsA(isA<Object>()),
        );
      },
    );

    test(
      'Dateibasierter Bildspeicher: speichern, lesen, verwaiste Bilder entfernen',
      () async {
        final dir = await Directory.systemTemp.createTemp('nexart_img_');
        addTearDown(() => dir.delete(recursive: true));
        final store = FileImageStore(
          Directory('${dir.path}/images'),
          processor: (r) async => processImageSync(r),
        );
        final a = await store.saveImage(png(1200, 800), maxSide: 600);
        final b = await store.saveImage(png(100, 100));
        expect(await store.listIds(), unorderedEquals(<String>[a, b]));
        final bytes = (await store.readBytes(a))!;
        expect(img.decodeJpg(bytes)!.width, 600);
        expect(store.provider(a), isNotNull);
        expect(store.provider('fehlt'), isNull);
        expect(await store.readBytes('../etc/passwd'), isNull);

        expect(await store.deleteUnreferenced(<String>{a}), 1);
        expect(await store.listIds(), <String>[a]);
        await store.clear();
        expect(await store.listIds(), isEmpty);
      },
    );
  });
}
