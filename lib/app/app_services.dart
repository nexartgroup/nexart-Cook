import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/background.dart';
import '../core/clock.dart';
import '../data/database/app_database.dart';
import '../data/images/image_store.dart';
import '../data/repositories/repositories.dart';
import '../data/services/auto_backup_store.dart';
import '../data/services/backup_service.dart';
import '../data/services/bring_account_store.dart';
import '../data/services/bring_api.dart';
import '../data/services/commons_search.dart';
import '../data/services/folder_service.dart';
import '../data/services/image_fetcher.dart';
import '../data/services/incoming_files.dart';
import '../data/services/ocr_engine.dart';
import '../data/services/platform_services.dart';
import '../data/services/product_import_service.dart';
import '../data/services/product_lookup.dart';
import '../data/services/product_search.dart';
import '../data/services/recipe_import_service.dart';
import '../data/services/screen_awake.dart';
import '../data/services/voice_input.dart';
import '../data/services/web_fetcher.dart';
import '../data/sqlite/sqlite_repositories.dart';
import '../data/sync/sync_network.dart';
import '../data/sync/sync_store.dart';

/// Alle Dienste der App an einer Stelle. Produktiv mit SQLite und
/// Android-Diensten, in Tests mit Speicher-Varianten und Attrappen.
class AppServices {
  AppServices({
    required this.clock,
    required this.repositories,
    required this.images,
    required this.backup,
    required this.share,
    required this.files,
    required this.ocr,
    required this.web,
    required this.importer,
    required this.screenAwake,
    required this.bringApi,
    required this.bringStore,
    required this.productImporter,
    required this.productSearch,
    required this.commonsSearch,
    required this.imageFetcher,
    required this.folders,
    required this.autoBackupStore,
    required this.incoming,
    required this.syncNetwork,
    required this.syncStore,
    required this.voice,
    this.onClose,
  });

  final Clock clock;
  final Repositories repositories;
  final ImageStore images;
  final BackupService backup;
  final ShareService share;
  final FileService files;
  final OcrEngine ocr;
  final WebFetcher web;
  final RecipeImportService importer;
  final ScreenAwake screenAwake;
  final BringApi bringApi;
  final BringAccountStore bringStore;
  final ProductImportService productImporter;
  final ProductSearch productSearch;
  final CommonsSearch commonsSearch;
  final ImageFetcher imageFetcher;
  final FolderService folders;
  final AutoBackupStore autoBackupStore;
  final IncomingFiles incoming;
  final SyncNetwork syncNetwork;
  final SyncStore syncStore;
  final VoiceInput voice;
  final Future<void> Function()? onClose;

  /// Kopie mit einzelnen ausgetauschten Diensten (für Tests und Sonderfälle).
  /// [onClose] wird nicht übernommen: geschlossen wird nur das Original.
  AppServices copyWith({
    Clock? clock,
    Repositories? repositories,
    ImageStore? images,
    BackupService? backup,
    ShareService? share,
    FileService? files,
    OcrEngine? ocr,
    WebFetcher? web,
    RecipeImportService? importer,
    ScreenAwake? screenAwake,
    BringApi? bringApi,
    BringAccountStore? bringStore,
    ProductImportService? productImporter,
    ProductSearch? productSearch,
    CommonsSearch? commonsSearch,
    ImageFetcher? imageFetcher,
    FolderService? folders,
    AutoBackupStore? autoBackupStore,
    IncomingFiles? incoming,
    SyncNetwork? syncNetwork,
    SyncStore? syncStore,
    VoiceInput? voice,
  }) => AppServices(
    clock: clock ?? this.clock,
    repositories: repositories ?? this.repositories,
    images: images ?? this.images,
    backup: backup ?? this.backup,
    share: share ?? this.share,
    files: files ?? this.files,
    ocr: ocr ?? this.ocr,
    web: web ?? this.web,
    importer: importer ?? this.importer,
    screenAwake: screenAwake ?? this.screenAwake,
    bringApi: bringApi ?? this.bringApi,
    bringStore: bringStore ?? this.bringStore,
    productImporter: productImporter ?? this.productImporter,
    productSearch: productSearch ?? this.productSearch,
    commonsSearch: commonsSearch ?? this.commonsSearch,
    imageFetcher: imageFetcher ?? this.imageFetcher,
    folders: folders ?? this.folders,
    autoBackupStore: autoBackupStore ?? this.autoBackupStore,
    incoming: incoming ?? this.incoming,
    syncNetwork: syncNetwork ?? this.syncNetwork,
    syncStore: syncStore ?? this.syncStore,
    voice: voice ?? this.voice,
  );

  /// Produktivstart: öffnet die Datenbank im App-Verzeichnis.
  static Future<AppServices> create() async {
    final supportDir = await getApplicationSupportDirectory();
    await supportDir.create(recursive: true);
    final database = await AppDatabase.open(
      p.join(supportDir.path, AppDatabase.fileName),
    );
    final repositories = createSqliteRepositories(database);
    final images = FileImageStore(Directory(p.join(supportDir.path, 'images')));
    const clock = SystemClock();
    final ocr = MethodChannelOcrEngine();
    final web = HttpWebFetcher();
    return AppServices(
      clock: clock,
      repositories: repositories,
      images: images,
      backup: BackupService(store: repositories.data, images: images),
      share: PlatformShareService(),
      files: PlatformFileService(),
      ocr: ocr,
      web: web,
      importer: RecipeImportService(web: web, ocr: ocr, runner: isolateRunner),
      screenAwake: WakelockScreenAwake(),
      bringApi: HttpBringApi(),
      bringStore: SecureBringAccountStore(),
      productImporter: ProductImportService(
        lookup: OpenFoodFactsLookup(),
        ocr: ocr,
        runner: isolateRunner,
      ),
      productSearch: OpenFoodFactsSearch(),
      commonsSearch: WikimediaCommonsSearch(),
      imageFetcher: HttpImageFetcher(),
      folders: const MethodChannelFolderService(),
      autoBackupStore: FileAutoBackupStore(
        File(p.join(supportDir.path, 'auto_backup.json')),
      ),
      incoming: const MethodChannelIncomingFiles(),
      syncNetwork: const IoSyncNetwork(),
      syncStore: FileSyncStore(Directory(p.join(supportDir.path, 'sync'))),
      voice: MethodChannelVoiceInput(),
      onClose: database.close,
    );
  }
}
