import 'package:sqflite/sqflite.dart';

/// Ein Schritt des Datenbankschemas. Die Datenbankversion entspricht der
/// Anzahl der Schritte; neue Schritte werden nur ANGEHÄNGT, bestehende nie
/// verändert (sonst stimmen bereits installierte Datenbanken nicht mehr).
typedef DbMigration = Future<void> Function(DatabaseExecutor db);

/// Schema der App. Fremdschlüssel sichern die Datenintegrität:
///  * Schritte können nur Zutaten desselben Rezepts verbrauchen,
///  * beim Löschen eines Rezepts verschwinden seine Zutaten, Schritte und
///    Wochenplan-Einträge, beim Löschen einer Person ihre Zuordnungen.
abstract final class AppMigrations {
  static final List<DbMigration> all = <DbMigration>[_v1, _v2, _v3];

  static int get latestVersion => all.length;

  static Future<void> _v1(DatabaseExecutor db) async {
    const statements = <String>[
      '''
CREATE TABLE households (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  settings_json TEXT NOT NULL DEFAULT '{}'
)''',
      '''
CREATE TABLE persons (
  id TEXT PRIMARY KEY NOT NULL,
  household_id TEXT NOT NULL REFERENCES households(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  image_id TEXT,
  tags_json TEXT NOT NULL DEFAULT '[]',
  diets_json TEXT NOT NULL DEFAULT '[]',
  restrictions_json TEXT NOT NULL DEFAULT '[]',
  active INTEGER NOT NULL DEFAULT 1,
  sort_order INTEGER NOT NULL DEFAULT 0
)''',
      '''
CREATE TABLE recipes (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  source TEXT,
  image_id TEXT,
  yield_amount REAL NOT NULL,
  yield_unit TEXT NOT NULL,
  scaling_mode TEXT NOT NULL,
  duration_minutes INTEGER,
  tags_json TEXT NOT NULL DEFAULT '[]',
  diets_json TEXT NOT NULL DEFAULT '[]',
  notes TEXT,
  favorite INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  last_cooked_at INTEGER
)''',
      'CREATE INDEX idx_recipes_name ON recipes(name COLLATE NOCASE)',
      '''
CREATE TABLE recipe_ingredients (
  id TEXT NOT NULL,
  recipe_id TEXT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  position INTEGER NOT NULL,
  name TEXT NOT NULL,
  amount REAL NOT NULL,
  unit TEXT NOT NULL,
  category_id TEXT NOT NULL,
  tags_json TEXT NOT NULL DEFAULT '[]',
  conversion_json TEXT,
  note TEXT,
  PRIMARY KEY (recipe_id, id)
)''',
      '''
CREATE TABLE recipe_steps (
  id TEXT NOT NULL,
  recipe_id TEXT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  position INTEGER NOT NULL,
  text TEXT NOT NULL,
  timer_seconds INTEGER,
  PRIMARY KEY (recipe_id, id)
)''',
      '''
CREATE TABLE step_ingredient_uses (
  recipe_id TEXT NOT NULL,
  step_id TEXT NOT NULL,
  position INTEGER NOT NULL,
  ingredient_id TEXT NOT NULL,
  amount REAL NOT NULL,
  unit TEXT NOT NULL,
  PRIMARY KEY (recipe_id, step_id, position),
  FOREIGN KEY (recipe_id, step_id) REFERENCES recipe_steps(recipe_id, id) ON DELETE CASCADE,
  FOREIGN KEY (recipe_id, ingredient_id) REFERENCES recipe_ingredients(recipe_id, id) ON DELETE CASCADE
)''',
      '''
CREATE TABLE meal_entries (
  id TEXT PRIMARY KEY NOT NULL,
  date TEXT NOT NULL,
  slot_id TEXT NOT NULL,
  recipe_id TEXT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  quantity REAL NOT NULL,
  position INTEGER NOT NULL DEFAULT 0
)''',
      'CREATE INDEX idx_meal_entries_date ON meal_entries(date)',
      '''
CREATE TABLE meal_entry_persons (
  entry_id TEXT NOT NULL REFERENCES meal_entries(id) ON DELETE CASCADE,
  person_id TEXT NOT NULL REFERENCES persons(id) ON DELETE CASCADE,
  position INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (entry_id, person_id)
)''',
      '''
CREATE TABLE manual_shopping_items (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  category_id TEXT NOT NULL,
  amount REAL,
  unit TEXT,
  checked INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
)''',
      '''
CREATE TABLE shopping_checks (
  week_key TEXT NOT NULL,
  item_key TEXT NOT NULL,
  PRIMARY KEY (week_key, item_key)
)''',
      '''
CREATE TABLE pantry_items (
  id TEXT PRIMARY KEY NOT NULL,
  name TEXT NOT NULL,
  amount REAL NOT NULL,
  unit TEXT NOT NULL,
  conversion_json TEXT
)''',
      '''
CREATE TABLE custom_categories (
  id TEXT PRIMARY KEY NOT NULL,
  names_json TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 100
)''',
      '''
CREATE TABLE settings (
  key TEXT PRIMARY KEY NOT NULL,
  value_json TEXT NOT NULL
)''',
      '''
CREATE TABLE cooking_session (
  id TEXT PRIMARY KEY NOT NULL,
  json TEXT NOT NULL
)''',
    ];
    for (final statement in statements) {
      await db.execute(statement);
    }
  }

  /// Namensnennung zu Rezeptbildern aus offenen Quellen.
  static Future<void> _v2(DatabaseExecutor db) =>
      db.execute('ALTER TABLE recipes ADD COLUMN image_credit TEXT');

  /// Haltbarkeit im Vorrat.
  static Future<void> _v3(DatabaseExecutor db) =>
      db.execute('ALTER TABLE pantry_items ADD COLUMN expires_on TEXT');
}
