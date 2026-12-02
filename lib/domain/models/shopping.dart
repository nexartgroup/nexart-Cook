import '../../core/json_utils.dart';
import '../../core/week.dart';
import '../units/conversion_info.dart';
import '../units/quantity.dart';
import '../units/unit_def.dart';

/// Herkunft eines Einkaufslisteneintrags.
enum ShoppingSource { auto, manual }

/// Vom Benutzer von Hand ergänzter Artikel.
class ManualShoppingItem {
  const ManualShoppingItem({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.createdAt,
    this.quantity,
    this.checked = false,
  });

  final String id;
  final String name;
  final String categoryId;
  final Quantity? quantity;
  final bool checked;
  final DateTime createdAt;

  ManualShoppingItem copyWith({
    String? name,
    String? categoryId,
    Quantity? quantity,
    bool clearQuantity = false,
    bool? checked,
  }) => ManualShoppingItem(
    id: id,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    quantity: clearQuantity ? null : (quantity ?? this.quantity),
    checked: checked ?? this.checked,
    createdAt: createdAt,
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'category': categoryId,
    if (quantity != null) 'amount': quantity!.amount,
    if (quantity != null) 'unit': quantity!.unitId,
    'checked': checked,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory ManualShoppingItem.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    final amount = readOptionalDouble(map, 'amount', path);
    return ManualShoppingItem(
      id: readString(map, 'id', path),
      name: readString(map, 'name', path),
      categoryId: readString(map, 'category', path, fallback: 'other'),
      quantity: amount == null
          ? null
          : Quantity(
              amount,
              readString(map, 'unit', path, fallback: UnitIds.none),
            ),
      checked: readBool(map, 'checked', path, fallback: false),
      createdAt: readDate(map, 'createdAt', path, fallback: DateTime.now()),
    );
  }
}

/// Abgehakter Zustand eines automatisch erzeugten Artikels. Automatische
/// Artikel werden immer neu aus der Planung berechnet; nur der Haken wird
/// gespeichert (Schlüssel = Woche + Zutat + Einheit).
class ShoppingCheck {
  const ShoppingCheck({required this.weekKey, required this.itemKey});

  final String weekKey;
  final String itemKey;

  JsonMap toJson() => <String, Object?>{'week': weekKey, 'item': itemKey};

  factory ShoppingCheck.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return ShoppingCheck(
      weekKey: readString(map, 'week', path),
      itemKey: readString(map, 'item', path),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ShoppingCheck &&
      other.weekKey == weekKey &&
      other.itemKey == itemKey;

  @override
  int get hashCode => Object.hash(weekKey, itemKey);
}

/// Vorhandener Vorrat einer Zutat; mindert den Einkaufsbedarf.
///
/// Einträge, die durch Abhaken auf der Einkaufsliste entstehen, tragen ihre
/// Herkunft in der ID ([purchaseIdForAuto], [purchaseIdForManual]). So bleiben
/// Datenbank und Backup-Format unverändert, und ältere App-Versionen sehen
/// einfach gewöhnliche Vorratseinträge.
class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.conversion,
    this.expiresOn,
  });

  /// Vorsilbe der IDs gekaufter Einträge.
  static const String purchasePrefix = 'buy:';

  /// ID des Eintrags zu einer abgehakten, aus dem Wochenplan berechneten Zeile
  /// ([lineKey] = `ingredientKey|unit`).
  static String purchaseIdForAuto(String weekKey, String lineKey) =>
      '$purchasePrefix$weekKey|$lineKey';

  /// ID des Eintrags zu einem abgehakten manuellen Artikel.
  static String purchaseIdForManual(String manualId) =>
      '${purchasePrefix}manual:$manualId';

  final String id;
  final String name;
  final Quantity quantity;
  final ConversionInfo? conversion;

  /// Haltbar bis (Tag ohne Uhrzeit), falls angegeben.
  final DateTime? expiresOn;

  /// Herkunft nach der Vorsilbe (`<Woche>|<Zeilenschlüssel>` oder
  /// `manual:<ID>`); `null` bei von Hand angelegten Einträgen.
  String? get purchaseKey => id.startsWith(purchasePrefix)
      ? id.substring(purchasePrefix.length)
      : null;

  /// Stammt der Eintrag vom Abhaken eines Einkaufs?
  bool get isPurchase => purchaseKey != null;

  PantryItem copyWith({
    String? id,
    String? name,
    Quantity? quantity,
    DateTime? expiresOn,
    bool clearExpiry = false,
  }) => PantryItem(
    id: id ?? this.id,
    name: name ?? this.name,
    quantity: quantity ?? this.quantity,
    conversion: conversion,
    expiresOn: clearExpiry ? null : (expiresOn ?? this.expiresOn),
  );

  JsonMap toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'amount': quantity.amount,
    'unit': quantity.unitId,
    if (conversion != null && !conversion!.isEmpty)
      'conversion': conversion!.toJson(),
    if (expiresOn != null) 'expiresOn': dateKey(expiresOn!),
  };

  factory PantryItem.fromJson(Object? json, String path) {
    final map = asMap(json, path);
    return PantryItem(
      id: readString(map, 'id', path),
      name: readString(map, 'name', path),
      quantity: Quantity(
        readDouble(map, 'amount', path),
        readString(map, 'unit', path, fallback: UnitIds.none),
      ),
      conversion: ConversionInfo.fromJson(map['conversion']),
      expiresOn: tryParseDateKey(readOptionalString(map, 'expiresOn', path)),
    );
  }
}

/// Eine Zeile der berechneten Einkaufsliste (automatisch oder manuell).
class ShoppingLine {
  const ShoppingLine({
    required this.key,
    required this.name,
    required this.quantity,
    required this.categoryId,
    required this.source,
    required this.checked,
    this.manualId,
  });

  /// Stabiler Schlüssel für Haken: `ingredientKey|unit` (automatisch) bzw.
  /// `manual:<id>`.
  final String key;
  final String name;
  final Quantity? quantity;
  final String categoryId;
  final ShoppingSource source;
  final bool checked;
  final String? manualId;
}
