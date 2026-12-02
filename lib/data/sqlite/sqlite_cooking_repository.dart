import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/cooking/cooking_session.dart';
import '../database/app_database.dart';
import '../repositories/repositories.dart';

class SqliteCookingSessionRepository implements CookingSessionRepository {
  SqliteCookingSessionRepository(this._db);

  final Database _db;

  @override
  Future<CookingSession?> load() => guardStorage(() async {
    final rows = await _db.query('cooking_session', limit: 1);
    if (rows.isEmpty) return null;
    try {
      return CookingSession.fromJson(
        jsonDecode(rows.first['json']! as String),
        'cookingSession',
      );
    } on Object {
      // Unlesbarer Kochfortschritt darf die App nicht blockieren.
      await _db.delete('cooking_session');
      return null;
    }
  });

  @override
  Future<void> save(CookingSession session) => guardStorage(
    () => _db.transaction((txn) async {
      await txn.delete('cooking_session');
      await txn.insert('cooking_session', <String, Object?>{
        'id': session.id,
        'json': jsonEncode(session.toJson()),
      });
    }),
  );

  @override
  Future<void> clear() => guardStorage(() => _db.delete('cooking_session'));
}
