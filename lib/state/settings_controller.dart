import 'package:flutter/material.dart';

import '../data/repositories/repositories.dart';

/// Dauerhaft gespeicherte Einstellungen der App.
class SettingsController extends ChangeNotifier {
  SettingsController(this._repository);

  final SettingsRepository _repository;

  static const String keyThemeMode = 'themeMode';
  static const String keyLanguage = 'language';
  static const String keyVisualAlert = 'visualAlertEnabled';
  static const String keyReduceMotion = 'reduceMotion';
  static const String keyHaptics = 'hapticsEnabled';
  static const String keyKeepScreenOn = 'keepScreenOn';
  static const String keyVoiceControl = 'voiceControl';
  static const String keyWebImportConsent = 'webImportConsent';
  static const String keyProductLookupConsent = 'productLookupConsent';
  static const String keyOnlineSearchConsent = 'onlineSearchConsent';

  /// Sprachen, in denen die Oberfläche vorliegt (erweiterbar).
  static const List<String> supportedLanguages = <String>['de', 'en'];

  ThemeMode _themeMode = ThemeMode.system;
  String? _languageCode;
  bool _visualAlertEnabled = true;
  bool _reduceMotion = false;
  bool _hapticsEnabled = true;
  bool _keepScreenOn = true;
  bool _voiceControl = false;
  bool _webImportConsent = false;
  bool _productLookupConsent = false;
  bool _onlineSearchConsent = false;
  bool _loaded = false;

  bool get loaded => _loaded;
  ThemeMode get themeMode => _themeMode;

  /// `null` = Systemsprache.
  String? get languageCode => _languageCode;
  Locale? get locale => _languageCode == null ? null : Locale(_languageCode!);

  /// Optisches Timer-Signal (Korall/Petrol-Blinken) im Kochmodus.
  bool get visualAlertEnabled => _visualAlertEnabled;

  /// Bewegungen reduzieren (zusätzlich zur Systemeinstellung).
  bool get reduceMotion => _reduceMotion;
  bool get hapticsEnabled => _hapticsEnabled;

  /// Bildschirm im Kochmodus anlassen.
  bool get keepScreenOn => _keepScreenOn;

  /// Im Kochmodus auf Zurufe hören.
  bool get voiceControl => _voiceControl;

  /// Der Benutzer hat dauerhaft zugestimmt, dass beim Weblink-Import eine
  /// Webseite geladen wird ("Nicht mehr fragen"). Ohne Zustimmung erscheint
  /// vor jedem Abruf ein Bestätigungsdialog.
  bool get webImportConsent => _webImportConsent;

  /// Der Benutzer hat dauerhaft zugestimmt, dass der Produkt-Import eine
  /// Strichcode-Nummer bei Open Food Facts nachschlägt ("Nicht mehr fragen").
  /// Ohne Zustimmung fragt jede Suche nach.
  bool get productLookupConsent => _productLookupConsent;

  /// Der Benutzer hat dauerhaft zugestimmt, dass die Online-Suche seine
  /// Suchwörter an Open Food Facts bzw. Wikimedia Commons sendet und Fotos von
  /// dort lädt ("Nicht mehr fragen").
  bool get onlineSearchConsent => _onlineSearchConsent;

  Future<void> load() async {
    final values = await _repository.loadAll();
    apply(values);
    _loaded = true;
    notifyListeners();
  }

  /// Übernimmt Einstellungen aus einem Schlüssel-Wert-Bestand (auch nach Restore).
  void apply(Map<String, Object?> values) {
    _themeMode = _themeFromName(values[keyThemeMode] as String?);
    final language = values[keyLanguage];
    _languageCode = language is String && supportedLanguages.contains(language)
        ? language
        : null;
    _visualAlertEnabled = values[keyVisualAlert] as bool? ?? true;
    _reduceMotion = values[keyReduceMotion] as bool? ?? false;
    _hapticsEnabled = values[keyHaptics] as bool? ?? true;
    _keepScreenOn = values[keyKeepScreenOn] as bool? ?? true;
    _voiceControl = values[keyVoiceControl] as bool? ?? false;
    _webImportConsent = values[keyWebImportConsent] as bool? ?? false;
    _productLookupConsent = values[keyProductLookupConsent] as bool? ?? false;
    _onlineSearchConsent = values[keyOnlineSearchConsent] as bool? ?? false;
  }

  static ThemeMode _themeFromName(String? name) => ThemeMode.values.firstWhere(
    (m) => m.name == name,
    orElse: () => ThemeMode.system,
  );

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _repository.set(keyThemeMode, mode.name);
  }

  Future<void> setLanguage(String? languageCode) async {
    _languageCode = languageCode;
    notifyListeners();
    await _repository.set(keyLanguage, languageCode);
  }

  Future<void> setVisualAlertEnabled(bool value) async {
    _visualAlertEnabled = value;
    notifyListeners();
    await _repository.set(keyVisualAlert, value);
  }

  Future<void> setReduceMotion(bool value) async {
    _reduceMotion = value;
    notifyListeners();
    await _repository.set(keyReduceMotion, value);
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    notifyListeners();
    await _repository.set(keyHaptics, value);
  }

  Future<void> setKeepScreenOn(bool value) async {
    _keepScreenOn = value;
    notifyListeners();
    await _repository.set(keyKeepScreenOn, value);
  }

  Future<void> setVoiceControl(bool value) async {
    _voiceControl = value;
    notifyListeners();
    await _repository.set(keyVoiceControl, value);
  }

  Future<void> setWebImportConsent(bool value) async {
    _webImportConsent = value;
    notifyListeners();
    await _repository.set(keyWebImportConsent, value);
  }

  Future<void> setProductLookupConsent(bool value) async {
    _productLookupConsent = value;
    notifyListeners();
    await _repository.set(keyProductLookupConsent, value);
  }

  Future<void> setOnlineSearchConsent(bool value) async {
    _onlineSearchConsent = value;
    notifyListeners();
    await _repository.set(keyOnlineSearchConsent, value);
  }

  /// Bewegungen sind reduziert, wenn App-Einstellung ODER System es verlangen.
  bool effectiveReduceMotion(BuildContext context) =>
      _reduceMotion || MediaQuery.of(context).disableAnimations;
}
