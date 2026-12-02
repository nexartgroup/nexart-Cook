import 'dart:async';
import 'dart:typed_data';

import 'package:nexart_cook/data/services/bring_account_store.dart';
import 'package:nexart_cook/data/services/bring_api.dart';
import 'package:nexart_cook/data/services/ocr_engine.dart';
import 'package:nexart_cook/data/services/platform_services.dart';
import 'package:nexart_cook/data/services/product_lookup.dart';
import 'package:nexart_cook/data/services/web_fetcher.dart';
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
