import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexart_cook/app/app.dart';
import 'package:nexart_cook/app/app_services.dart';
import 'package:nexart_cook/app/app_state.dart';
import 'package:nexart_cook/core/background.dart';
import 'package:nexart_cook/core/clock.dart';
import 'package:nexart_cook/data/images/image_store.dart';
import 'package:nexart_cook/data/memory/in_memory_store.dart';
import 'package:nexart_cook/data/services/auto_backup_store.dart';
import 'package:nexart_cook/data/services/backup_service.dart';
import 'package:nexart_cook/data/services/product_import_service.dart';
import 'package:nexart_cook/data/services/recipe_import_service.dart';
import 'package:nexart_cook/data/services/screen_awake.dart';
import 'package:nexart_cook/data/sync/sync_store.dart';
import 'package:nexart_cook/domain/backup/backup_data.dart';
import 'package:nexart_cook/l10n/app_localizations.dart';
import 'package:nexart_cook/shared/theme/app_theme.dart';
import 'package:provider/provider.dart';

import 'builders.dart';
import 'fakes.dart';

/// Komplette Testumgebung: Speicher im Arbeitsspeicher, Attrappen für
/// Plattformdienste, steuerbare Uhr.
class TestEnv {
  TestEnv._({
    required this.store,
    required this.images,
    required this.clock,
    required this.share,
    required this.files,
    required this.ocr,
    required this.web,
    required this.bringApi,
    required this.bringStore,
    required this.productLookup,
    required this.productSearch,
    required this.commons,
    required this.photos,
    required this.folders,
    required this.autoBackupStore,
    required this.incoming,
    required this.syncNetwork,
    required this.syncStore,
    required this.voice,
    required this.services,
  });

  final InMemoryStore store;
  final MemoryImageStore images;
  final FakeClock clock;
  final FakeShareService share;
  final FakeFileService files;
  final FakeOcrEngine ocr;
  final FakeWebFetcher web;
  final FakeBringApi bringApi;
  final MemoryBringAccountStore bringStore;
  final FakeProductLookup productLookup;
  final FakeProductSearch productSearch;
  final FakeCommonsSearch commons;
  final FakeImageFetcher photos;
  final FakeFolderService folders;
  final MemoryAutoBackupStore autoBackupStore;
  final FakeIncomingFiles incoming;
  final MemorySyncNetwork syncNetwork;
  final MemorySyncStore syncStore;
  final FakeVoiceInput voice;
  final AppServices services;

  /// Wird bei [pumpScreen]/[pumpApp] erzeugt.
  AppState? state;

  static Future<TestEnv> create({DateTime? now, BackupData? seed}) async {
    final store = InMemoryStore();
    final images = MemoryImageStore();
    final clock = FakeClock(now ?? DateTime(2026, 10, 7, 10)); // Mittwoch
    final share = FakeShareService();
    final files = FakeFileService();
    final ocr = FakeOcrEngine();
    final web = FakeWebFetcher();
    final bringApi = FakeBringApi(clock.now);
    final bringStore = MemoryBringAccountStore();
    final productLookup = FakeProductLookup();
    final productSearch = FakeProductSearch();
    final commons = FakeCommonsSearch();
    final photos = FakeImageFetcher();
    final folders = FakeFolderService();
    final autoBackupStore = MemoryAutoBackupStore();
    final incoming = FakeIncomingFiles();
    final syncNetwork = MemorySyncNetwork();
    final syncStore = MemorySyncStore();
    final voice = FakeVoiceInput();
    if (seed != null) {
      await store.data.replaceAll(seed);
      for (final image in seed.images) {
        await images.writeRaw(image.id, image.bytes);
      }
    }
    final services = AppServices(
      clock: clock,
      repositories: store.asRepositories(),
      images: images,
      backup: BackupService(
        store: store.data,
        images: images,
        runner: inlineRunner,
        now: clock.now,
      ),
      share: share,
      files: files,
      ocr: ocr,
      web: web,
      importer: RecipeImportService(web: web, ocr: ocr, runner: inlineRunner),
      screenAwake: NoopScreenAwake(),
      bringApi: bringApi,
      bringStore: bringStore,
      productImporter: ProductImportService(
        lookup: productLookup,
        ocr: ocr,
        runner: inlineRunner,
      ),
      productSearch: productSearch,
      commonsSearch: commons,
      imageFetcher: photos,
      folders: folders,
      autoBackupStore: autoBackupStore,
      incoming: incoming,
      syncNetwork: syncNetwork,
      syncStore: syncStore,
      voice: voice,
    );
    return TestEnv._(
      store: store,
      images: images,
      clock: clock,
      share: share,
      files: files,
      ocr: ocr,
      web: web,
      bringApi: bringApi,
      bringStore: bringStore,
      productLookup: productLookup,
      productSearch: productSearch,
      commons: commons,
      photos: photos,
      folders: folders,
      autoBackupStore: autoBackupStore,
      incoming: incoming,
      syncNetwork: syncNetwork,
      syncStore: syncStore,
      voice: voice,
      services: services,
    );
  }

  /// Beispielbestand (Pasta + TK-Pizza, zwei Personen, Plan, Einkauf).
  static Future<TestEnv> withSampleData({DateTime? now}) =>
      create(now: now, seed: sampleBackupData());
}

/// Startet die komplette App (mit Navigationsleiste) in der Testumgebung.
Future<void> pumpApp(
  WidgetTester tester,
  TestEnv env, {
  Locale locale = const Locale('de'),
}) async {
  tester.platformDispatcher.localeTestValue = locale;
  tester.platformDispatcher.localesTestValue = <Locale>[locale];
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    NexartCookApp(servicesFuture: Future<AppServices>.value(env.services)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

/// Zeigt nur [screen] (mit allen Providern, Theme und Lokalisierung).
/// [locale] steuert die Sprache der Oberfläche (Standard Deutsch).
Future<AppState> pumpScreen(
  WidgetTester tester,
  TestEnv env,
  Widget screen, {
  Locale locale = const Locale('de'),
  ThemeMode themeMode = ThemeMode.light,
  Size? size,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  final state = AppState(env.services);
  env.state = state;
  await state.bootstrap();
  addTearDown(() async {
    await state.dispose();
  });
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AppState>.value(value: state),
        Provider<AppServices>.value(value: state.services),
        ChangeNotifierProvider.value(value: state.settings),
        ChangeNotifierProvider.value(value: state.catalog),
        ChangeNotifierProvider.value(value: state.household),
        ChangeNotifierProvider.value(value: state.recipes),
        ChangeNotifierProvider.value(value: state.plan),
        ChangeNotifierProvider.value(value: state.shopping),
        ChangeNotifierProvider.value(value: state.cooking),
        ChangeNotifierProvider.value(value: state.bring),
        ChangeNotifierProvider.value(value: state.autoBackup),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: screen,
      ),
    ),
  );
  await tester.pump();
  return state;
}
