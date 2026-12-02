import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../core/ids.dart';

/// Anmeldung bei Bring!: Zugriffs- und Erneuerungsschlüssel, nie das Passwort.
class BringSession {
  const BringSession({
    required this.userUuid,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.email,
    this.name,
  });

  final String userUuid;
  final String accessToken;
  final String refreshToken;

  /// Zeitpunkt, ab dem [accessToken] erneuert werden muss.
  final DateTime expiresAt;
  final String email;
  final String? name;

  BringSession copyWith({
    String? accessToken,
    String? refreshToken,
    DateTime? expiresAt,
  }) => BringSession(
    userUuid: userUuid,
    accessToken: accessToken ?? this.accessToken,
    refreshToken: refreshToken ?? this.refreshToken,
    expiresAt: expiresAt ?? this.expiresAt,
    email: email,
    name: name,
  );

  Map<String, Object?> toJson() => <String, Object?>{
    'userUuid': userUuid,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'email': email,
    if (name != null) 'name': name,
  };

  static BringSession? fromJson(Object? json) {
    if (json is! Map) return null;
    final userUuid = json['userUuid'];
    final accessToken = json['accessToken'];
    final refreshToken = json['refreshToken'];
    final expiresAt = DateTime.tryParse('${json['expiresAt']}');
    final email = json['email'];
    if (userUuid is! String ||
        accessToken is! String ||
        refreshToken is! String ||
        expiresAt == null ||
        email is! String) {
      return null;
    }
    final name = json['name'];
    return BringSession(
      userUuid: userUuid,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: expiresAt,
      email: email,
      name: name is String ? name : null,
    );
  }
}

/// Eine Einkaufsliste im Bring!-Konto.
class BringList {
  const BringList({required this.uuid, required this.name});

  final String uuid;
  final String name;
}

/// Ein Artikel für Bring!: Name plus Menge als freier Text ("2 Zehen").
class BringEntry {
  const BringEntry({required this.name, this.spec = ''});

  final String name;
  final String spec;
}

enum BringError {
  /// E-Mail oder Passwort stimmen nicht.
  invalidCredentials,

  /// Die E-Mail-Adresse hat kein gültiges Format.
  invalidEmail,

  /// Zugriffsschlüssel abgelaufen und nicht erneuerbar: neu anmelden.
  authExpired,

  /// Kein Netz (Flugmodus, DNS-Fehler).
  offline,
  timeout,
  secureConnectionFailed,
  rateLimited,

  /// Bring! antwortet mit einem Serverfehler.
  serverError,

  /// Antwort in unbekannter Form: Bring! hat die Schnittstelle vermutlich
  /// geändert.
  unexpectedResponse,
}

class BringException implements Exception {
  const BringException(this.error, {this.statusCode});

  final BringError error;
  final int? statusCode;

  @override
  String toString() =>
      'BringException($error${statusCode == null ? '' : ', $statusCode'})';
}

/// Ergebnis des Hinzufügens: wie viele Artikel Bring! angenommen hat.
class BringAddResult {
  const BringAddResult({required this.added});

  final int added;
}

/// Zugriff auf die (inoffizielle) Bring!-REST-Schnittstelle. Wird nur durch
/// ausdrückliche Aktionen des Benutzers aufgerufen (Anmelden, Liste laden,
/// Artikel senden); es gibt keine Hintergrundabfragen.
abstract interface class BringApi {
  /// Meldet mit E-Mail und Passwort an. Das Passwort verlässt die App nur in
  /// dieser Anfrage an Bring! und wird nirgends gespeichert.
  Future<BringSession> login(String email, String password);

  /// Tauscht den Erneuerungsschlüssel gegen einen frischen Zugriffsschlüssel.
  Future<BringSession> refresh(BringSession session);

  Future<List<BringList>> loadLists(BringSession session);

  Future<BringAddResult> addItems(
    BringSession session,
    String listUuid,
    List<BringEntry> items,
  );
}

class HttpBringApi implements BringApi {
  HttpBringApi({
    Uri? baseUrl,
    this.timeout = const Duration(seconds: 20),
    DateTime Function()? now,
  }) : baseUrl = baseUrl ?? Uri.parse('https://api.getbring.com/rest/'),
       _now = now ?? DateTime.now;

  final Uri baseUrl;
  final Duration timeout;
  final DateTime Function() _now;

  /// Öffentlicher Client-Schlüssel der Bring!-Weboberfläche (nicht geheim, von
  /// offenen Bring!-Clients so verwendet).
  static const String _apiKey = 'cof4Nc6D8saplXjE3h3HXqHH8m7VU2i1Gs0g85Sp';

  /// Sicherheitsabstand: Schlüssel gelten schon kurz vor Ablauf als abgelaufen.
  static const Duration expirySafety = Duration(minutes: 1);

  Map<String, String> _baseHeaders() => <String, String>{
    'X-BRING-API-KEY': _apiKey,
    'X-BRING-CLIENT': 'webApp',
    'X-BRING-CLIENT-SOURCE': 'webApp',
    'X-BRING-COUNTRY': 'DE',
  };

  Map<String, String> _authHeaders(BringSession session) => <String, String>{
    ..._baseHeaders(),
    'Authorization': 'Bearer ${session.accessToken}',
    'X-BRING-USER-UUID': session.userUuid,
  };

  @override
  Future<BringSession> login(String email, String password) async {
    final address = email.trim();
    final response = await _send(
      'POST',
      'v2/bringauth',
      headers: _baseHeaders(),
      form: <String, String>{'email': address, 'password': password},
      isLogin: true,
    );
    final json = _decodeObject(response);
    final userUuid = json['uuid'];
    final accessToken = json['access_token'];
    final refreshToken = json['refresh_token'];
    final expiresIn = json['expires_in'];
    if (userUuid is! String ||
        accessToken is! String ||
        refreshToken is! String ||
        expiresIn is! num) {
      throw const BringException(BringError.unexpectedResponse);
    }
    final name = json['name'];
    final reportedEmail = json['email'];
    return BringSession(
      userUuid: userUuid,
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresAt: _now().add(Duration(seconds: expiresIn.toInt())),
      email: reportedEmail is String && reportedEmail.isNotEmpty
          ? reportedEmail
          : address,
      name: name is String && name.isNotEmpty ? name : null,
    );
  }

  @override
  Future<BringSession> refresh(BringSession session) async {
    final response = await _send(
      'POST',
      'v2/bringauth/token',
      headers: _baseHeaders(),
      form: <String, String>{
        'grant_type': 'refresh_token',
        'refresh_token': session.refreshToken,
      },
    );
    final json = _decodeObject(response);
    final accessToken = json['access_token'];
    final expiresIn = json['expires_in'];
    if (accessToken is! String || expiresIn is! num) {
      throw const BringException(BringError.unexpectedResponse);
    }
    final newRefresh = json['refresh_token'];
    return session.copyWith(
      accessToken: accessToken,
      refreshToken: newRefresh is String && newRefresh.isNotEmpty
          ? newRefresh
          : session.refreshToken,
      expiresAt: _now().add(Duration(seconds: expiresIn.toInt())),
    );
  }

  @override
  Future<List<BringList>> loadLists(BringSession session) async {
    final response = await _send(
      'GET',
      'v2/bringusers/${Uri.encodeComponent(session.userUuid)}/lists',
      headers: _authHeaders(session),
    );
    final json = _decodeObject(response);
    final lists = json['lists'];
    if (lists is! List) {
      throw const BringException(BringError.unexpectedResponse);
    }
    final result = <BringList>[];
    for (final entry in lists) {
      if (entry is! Map) continue;
      final uuid = entry['listUuid'];
      final name = entry['name'];
      if (uuid is String && uuid.isNotEmpty && name is String) {
        result.add(BringList(uuid: uuid, name: name));
      }
    }
    return result;
  }

  @override
  Future<BringAddResult> addItems(
    BringSession session,
    String listUuid,
    List<BringEntry> items,
  ) async {
    if (items.isEmpty) return const BringAddResult(added: 0);
    final list = Uri.encodeComponent(listUuid);
    try {
      await _send(
        'PUT',
        'v2/bringlists/$list/items',
        headers: _authHeaders(session),
        json: <String, Object?>{
          'changes': <Map<String, String>>[
            for (final item in items)
              <String, String>{
                'accuracy': '0.0',
                'altitude': '0.0',
                'latitude': '0.0',
                'longitude': '0.0',
                'itemId': item.name,
                'spec': item.spec,
                'uuid': generateId(),
                'operation': 'TO_PURCHASE',
              },
          ],
          'sender': '',
        },
      );
      return BringAddResult(added: items.length);
    } on BringException catch (e) {
      // Der Sammelweg ist neuer. Lehnt Bring! ihn als Anfrage ab (nicht wegen
      // Anmeldung oder Netz), geht es mit dem bewährten Einzelweg weiter.
      final code = e.statusCode;
      final clientRejected =
          e.error == BringError.unexpectedResponse &&
          code != null &&
          code >= 400 &&
          code < 500 &&
          code != 401 &&
          code != 429;
      if (!clientRejected) rethrow;
    }
    var added = 0;
    for (final item in items) {
      await _send(
        'PUT',
        'v2/bringlists/$list',
        headers: _authHeaders(session),
        form: <String, String>{
          'purchase': item.name,
          'recently': '',
          'specification': item.spec,
          'remove': '',
          'sender': 'null',
        },
      );
      added++;
    }
    return BringAddResult(added: added);
  }

  Map<String, Object?> _decodeObject(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return decoded.cast<String, Object?>();
    } on FormatException {
      // fällt unten in unexpectedResponse
    }
    throw const BringException(BringError.unexpectedResponse);
  }

  Future<String> _send(
    String method,
    String path, {
    required Map<String, String> headers,
    Map<String, String>? form,
    Map<String, Object?>? json,
    bool isLogin = false,
  }) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      return await _request(
        client,
        method,
        path,
        headers: headers,
        form: form,
        json: json,
        isLogin: isLogin,
      ).timeout(timeout * 2);
    } on BringException {
      rethrow;
    } on TimeoutException {
      throw const BringException(BringError.timeout);
    } on HandshakeException {
      throw const BringException(BringError.secureConnectionFailed);
    } on TlsException {
      throw const BringException(BringError.secureConnectionFailed);
    } on SocketException {
      throw const BringException(BringError.offline);
    } on HttpException {
      throw const BringException(BringError.unexpectedResponse);
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _request(
    HttpClient client,
    String method,
    String path, {
    required Map<String, String> headers,
    Map<String, String>? form,
    Map<String, Object?>? json,
    required bool isLogin,
  }) async {
    final uri = baseUrl.resolve(path);
    final request = await client.openUrl(method, uri);
    request.followRedirects = false;
    headers.forEach(request.headers.set);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    List<int>? body;
    if (form != null) {
      request.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
        charset: 'utf-8',
      );
      body = utf8.encode(
        form.entries
            .map(
              (e) =>
                  '${Uri.encodeQueryComponent(e.key)}='
                  '${Uri.encodeQueryComponent(e.value)}',
            )
            .join('&'),
      );
    } else if (json != null) {
      request.headers.contentType = ContentType(
        'application',
        'json',
        charset: 'utf-8',
      );
      body = utf8.encode(jsonEncode(json));
    }
    if (body != null) {
      request.contentLength = body.length;
      request.add(body);
    }
    final response = await request.close();
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
      if (builder.length > 2 * 1024 * 1024) {
        throw const BringException(BringError.unexpectedResponse);
      }
    }
    final text = utf8.decode(builder.takeBytes(), allowMalformed: true);
    final status = response.statusCode;
    if (status >= 200 && status < 300) return text;
    throw _errorFor(status, text, isLogin: isLogin);
  }

  BringException _errorFor(int status, String body, {required bool isLogin}) {
    if (status == 401) {
      return BringException(
        isLogin ? BringError.invalidCredentials : BringError.authExpired,
        statusCode: status,
      );
    }
    if (status == 400 && isLogin) {
      return BringException(BringError.invalidEmail, statusCode: status);
    }
    if (status == 429) {
      return BringException(BringError.rateLimited, statusCode: status);
    }
    if (status >= 500) {
      return BringException(BringError.serverError, statusCode: status);
    }
    return BringException(BringError.unexpectedResponse, statusCode: status);
  }
}
