import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:nexart_cook/data/services/bring_account_store.dart';
import 'package:nexart_cook/data/services/bring_api.dart';
import 'package:nexart_cook/data/services/commons_search.dart';
import 'package:nexart_cook/data/services/folder_service.dart';
import 'package:nexart_cook/data/services/image_fetcher.dart';
import 'package:nexart_cook/data/services/incoming_files.dart';
import 'package:nexart_cook/data/services/ocr_engine.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';
import 'package:nexart_cook/data/services/product_search.dart';
import 'package:nexart_cook/data/services/voice_input.dart';
import 'package:nexart_cook/data/services/web_fetcher.dart';
import 'package:nexart_cook/data/sync/sync_link.dart';
import 'package:nexart_cook/data/sync/sync_network.dart';
import 'package:nexart_cook/domain/backup/auto_backup.dart';
import 'package:nexart_cook/domain/products/online_photo.dart';
import 'package:nexart_cook/domain/products/product_info.dart';

/// Teilen-Attrappe: merkt sich alles, was geteilt werden sollte.
class FakeShareService implements ShareService {
  final List<({String fileName, Uint8List bytes, String mimeType})>
  sharedFiles = <({String fileName, Uint8List bytes, String mimeType})>[];
  final List<String> sharedTexts = <String>[];

  @override
  Future<void> shareFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? subject,
    String? text,
  }) async {
    sharedFiles.add((fileName: fileName, bytes: bytes, mimeType: mimeType));
  }

  @override
  Future<void> shareText(String text, {String? subject}) async =>
      sharedTexts.add(text);
}

/// Dateiauswahl-Attrappe: liefert vorbereitete Dateien/Bilder.
class FakeFileService implements FileService {
  final List<PickedFile?> files = <PickedFile?>[];
  final List<PickedFile?> images = <PickedFile?>[];
  Object? throwOnPick;

  @override
  Future<PickedFile?> pickFile({List<String>? extensions}) async {
    if (throwOnPick != null) throw throwOnPick!;
    return files.isEmpty ? null : files.removeAt(0);
  }

  @override
  Future<PickedFile?> pickImage(ImageSourceKind source) async {
    if (throwOnPick != null) throw throwOnPick!;
    return images.isEmpty ? null : images.removeAt(0);
  }
}

class FakeOcrEngine implements OcrEngine {
  bool available = true;
  String text = '';
  OcrException? error;
  int calls = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<String> recognize(
    Uint8List imageBytes, {
    String language = 'deu+eng',
  }) async {
    calls++;
    if (error != null) throw error!;
    return text;
  }
}

class FakeWebFetcher implements WebFetcher {
  final Map<String, String> pages = <String, String>{};
  WebFetchException? error;
  final List<String> requested = <String>[];

  @override
  Future<String> fetchHtml(String url) async {
    requested.add(url);
    if (error != null) throw error!;
    final page = pages[url];
    if (page == null) {
      throw const WebFetchException(WebFetchError.httpError, statusCode: 404);
    }
    return page;
  }
}

/// Produktdatenbank-Attrappe: kennt vorbereitete Produkte, merkt sich die
/// abgefragten Nummern und kann Fehler oder eine Wartezeit vorgeben.
class FakeProductLookup implements ProductLookup {
  final Map<String, ProductInfo> products = <String, ProductInfo>{};
  final List<String> requested = <String>[];

  /// Wird bei jeder Abfrage geworfen.
  Object? error;

  /// Solange gesetzt und nicht abgeschlossen, wartet jede Abfrage.
  Completer<void>? gate;

  @override
  Future<ProductInfo?> lookup(String barcode) async {
    requested.add(barcode);
    final wait = gate;
    if (wait != null) await wait.future;
    if (error != null) throw error!;
    return products[barcode];
  }
}

/// Namenssuche-Attrappe: liefert vorbereitete Treffer je Anfrage (sonst
/// [fallback]) und merkt sich die Anfragen.
class FakeProductSearch implements ProductSearch {
  final Map<String, List<ProductInfo>> results = <String, List<ProductInfo>>{};
  List<ProductInfo> fallback = <ProductInfo>[];
  final List<String> requested = <String>[];
  Object? error;
  Completer<void>? gate;

  @override
  Future<List<ProductInfo>> search(String query) async {
    requested.add(query);
    final wait = gate;
    if (wait != null) await wait.future;
    if (error != null) throw error!;
    return results[query] ?? fallback;
  }
}

class FakeCommonsSearch implements CommonsSearch {
  List<OnlinePhoto> photos = <OnlinePhoto>[];
  final List<String> requested = <String>[];
  Object? error;

  @override
  Future<List<OnlinePhoto>> search(String query) async {
    requested.add(query);
    if (error != null) throw error!;
    return photos;
  }
}

/// Foto-Attrappe: liefert ein kleines gültiges Bild für jede Adresse, die
/// nicht in [missing] steht.
class FakeImageFetcher implements ImageFetcher {
  final List<String> requested = <String>[];
  final Set<String> missing = <String>{};
  Object? error;

  /// 1 × 1 Pixel (PNG).
  static final Uint8List pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
    'WjR9awAAAABJRU5ErkJggg==',
  );

  @override
  Future<Uint8List> fetch(String url) async {
    requested.add(url);
    if (error != null) throw error!;
    if (missing.contains(url)) throw const ImageFetchException();
    return pixel;
  }
}

/// Bring!-Attrappe: kennt ein Konto, mehrere Listen und merkt sich alle
/// gesendeten Artikel. Schlüssel gelten nur, solange sie der zuletzt
/// ausgegebene sind (so lässt sich Ablauf nachstellen).
class FakeBringApi implements BringApi {
  FakeBringApi(this._now);

  final DateTime Function() _now;

  static const String knownEmail = 'anna@example.com';
  static const String knownPassword = 'geheim-123';

  /// Das Passwort, das die Attrappe gerade akzeptiert (ein Test kann es
  /// ändern, um einen Passwortwechsel bei Bring! nachzustellen).
  String password = knownPassword;

  List<BringList> lists = const <BringList>[
    BringList(uuid: 'l-home', name: 'Zuhause'),
    BringList(uuid: 'l-party', name: 'Party'),
  ];
  final List<({String listUuid, List<BringEntry> items})> added =
      <({String listUuid, List<BringEntry> items})>[];

  /// Wird bei der nächsten Anfrage geworfen (danach wieder `null`).
  BringException? failNext;

  /// Wird vor jeder Anmeldung aufgerufen und darf einen Fehler werfen.
  void Function()? onBeforeLogin;

  /// Erneuerung wird abgelehnt (Erneuerungsschlüssel abgelaufen).
  bool refreshRejected = false;
  int logins = 0;
  int refreshes = 0;
  int _counter = 0;
  String _validAccess = '';

  /// Macht den zuletzt ausgegebenen Zugriffsschlüssel ungültig.
  void invalidateAccessToken() => _validAccess = '';

  BringSession _newSession(String email, {BringSession? old}) {
    _counter++;
    _validAccess = 'access-$_counter';
    return BringSession(
      userUuid: old?.userUuid ?? 'user-1',
      accessToken: _validAccess,
      refreshToken: old?.refreshToken ?? 'refresh-$_counter',
      expiresAt: _now().add(const Duration(days: 7)),
      email: email,
      name: 'Anna',
    );
  }

  void _throwPending() {
    final pending = failNext;
    if (pending != null) {
      failNext = null;
      throw pending;
    }
  }

  void _requireValid(BringSession session) {
    if (session.accessToken != _validAccess) {
      throw const BringException(BringError.authExpired);
    }
  }

  @override
  Future<BringSession> login(String email, String password) async {
    onBeforeLogin?.call();
    _throwPending();
    if (!email.contains('@')) {
      throw const BringException(BringError.invalidEmail);
    }
    if (email.trim() != knownEmail || password != this.password) {
      throw const BringException(BringError.invalidCredentials);
    }
    logins++;
    return _newSession(email.trim());
  }

  @override
  Future<BringSession> refresh(BringSession session) async {
    _throwPending();
    if (refreshRejected) throw const BringException(BringError.authExpired);
    refreshes++;
    return _newSession(session.email, old: session);
  }

  @override
  Future<List<BringList>> loadLists(BringSession session) async {
    _throwPending();
    _requireValid(session);
    return lists;
  }

  /// Inhalt der gelesenen Liste.
  BringListContent content = const BringListContent();
  final List<String> readLocales = <String>[];

  @override
  Future<BringListContent> loadItems(
    BringSession session,
    String listUuid, {
    required String locale,
  }) async {
    _throwPending();
    _requireValid(session);
    readLocales.add(locale);
    return content;
  }

  @override
  Future<BringAddResult> addItems(
    BringSession session,
    String listUuid,
    List<BringEntry> items,
  ) async {
    _throwPending();
    _requireValid(session);
    added.add((listUuid: listUuid, items: items));
    return BringAddResult(added: items.length);
  }
}

/// Konto-Speicher im Arbeitsspeicher (statt Android-Schlüsselspeicher).
class MemoryBringAccountStore implements BringAccountStore {
  BringAccount? account;

  @override
  Future<BringAccount?> read() async => account;

  @override
  Future<void> write(BringAccount value) async => account = value;

  @override
  Future<void> clear() async => account = null;
}

/// Ordner im Arbeitsspeicher (statt Android-Ordnerzugriff).
class FakeFolderService implements FolderService {
  /// Was die Auswahl liefert; `null` = abgebrochen.
  BackupFolder? choice = const BackupFolder(
    uri: 'content://test/tree/Sicherungen',
    name: 'Sicherungen',
  );

  /// Dateien je Ordner-Adresse.
  final Map<String, Map<String, Uint8List>> folders =
      <String, Map<String, Uint8List>>{};
  final List<String> released = <String>[];
  FolderException? failure;
  int picks = 0;

  Map<String, Uint8List> filesIn(String folder) =>
      folders.putIfAbsent(folder, () => <String, Uint8List>{});

  void _check() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<BackupFolder?> pick() async {
    picks++;
    _check();
    return choice;
  }

  @override
  Future<List<FolderFile>> list(String folder) async {
    _check();
    return <FolderFile>[
      for (final e in filesIn(folder).entries)
        FolderFile(id: e.key, name: e.key, size: e.value.length),
    ];
  }

  @override
  Future<void> write(String folder, String name, Uint8List bytes) async {
    _check();
    filesIn(folder)[name] = bytes;
  }

  @override
  Future<Uint8List> read(String folder, String id) async {
    _check();
    final bytes = filesIn(folder)[id];
    if (bytes == null) throw const FolderException(unavailable: true);
    return bytes;
  }

  @override
  Future<void> delete(String folder, String id) async {
    _check();
    filesIn(folder).remove(id);
  }

  @override
  Future<void> release(String folder) async => released.add(folder);
}

/// Von anderen Apps geöffnete Dateien (statt Android-Intent).
class FakeIncomingFiles implements IncomingFiles {
  final List<IncomingFile> queue = <IncomingFile>[];

  @override
  Future<IncomingFile?> take() async =>
      queue.isEmpty ? null : queue.removeAt(0);
}

/// Netz im Arbeitsspeicher: wartende Handys sind sofort erreichbar.
class MemorySyncNetwork implements SyncNetwork {
  final List<MemorySyncServer> servers = <MemorySyncServer>[];

  /// Was die Suche findet, zusätzlich zu den wartenden Handys hier.
  final List<SyncAddress> others = <SyncAddress>[];

  /// Ein anderes Netz, das mitbenutzt wird (das zweite Handy).
  MemorySyncNetwork? peer;

  @override
  Future<SyncServer> serve(String name) async {
    final server = MemorySyncServer(name, 47632 + servers.length);
    servers.add(server);
    return server;
  }

  @override
  Future<SyncLink> connect(SyncAddress address) async {
    for (final server in <MemorySyncServer>[...?peer?.servers, ...servers]) {
      if (server.port == address.port && !server.closed) {
        final (near, far) = memoryLinks();
        server._incoming.add(far);
        return near;
      }
    }
    throw const SyncException(SyncError.unreachable);
  }

  @override
  Stream<List<SyncAddress>> discover() =>
      Stream<List<SyncAddress>>.value(<SyncAddress>[
        for (final server in <MemorySyncServer>[...?peer?.servers, ...servers])
          if (!server.closed)
            SyncAddress(
              host: '192.168.1.20',
              port: server.port,
              name: server.name,
            ),
        ...others,
      ]);
}

class MemorySyncServer implements SyncServer {
  MemorySyncServer(this.name, this.port);

  final String name;
  final StreamController<SyncLink> _incoming = StreamController<SyncLink>();
  bool closed = false;

  @override
  final int port;

  @override
  List<String> get addresses => const <String>['192.168.1.20'];

  @override
  Stream<SyncLink> get connections => _incoming.stream;

  @override
  Future<void> close() async {
    closed = true;
    unawaited(_incoming.close());
  }
}

/// Zwei verbundene Enden im Speicher.
(SyncLink, SyncLink) memoryLinks() {
  final toA = StreamController<List<int>>();
  final toB = StreamController<List<int>>();
  FramedSyncLink end(
    StreamController<List<int>> input,
    StreamController<List<int>> output,
  ) => FramedSyncLink(
    input: input.stream,
    write: (bytes) async {
      if (!output.isClosed) output.add(bytes);
    },
    close: () async {
      if (!output.isClosed) unawaited(output.close());
    },
  );
  return (end(toA, toB), end(toB, toA));
}

/// Spracherkennung zum Fernsteuern in Tests.
class FakeVoiceInput implements VoiceInput {
  bool available = true;
  bool permission = true;
  final List<String> started = <String>[];
  int stops = 0;
  final StreamController<VoiceEvent> _events =
      StreamController<VoiceEvent>.broadcast(sync: true);

  bool listening = false;

  void say(String text) => _events.add(VoiceHeard(<String>[text]));

  void giveUp(VoiceProblem problem) => _events.add(VoiceStopped(problem));

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Stream<VoiceEvent> get events => _events.stream;

  @override
  Future<void> start(String languageTag) async {
    started.add(languageTag);
    listening = true;
  }

  @override
  Future<void> stop() async {
    stops++;
    listening = false;
  }
}
