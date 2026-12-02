/// Feste Angaben zur App (werden in Backups und Exporten vermerkt).
abstract final class AppInfo {
  static const String name = 'neXart cook';

  /// Versionsname, der Teil vor dem Pluszeichen in `pubspec.yaml` (`version:`).
  /// Muss dazu passen; `test/core/app_info_test.dart` prüft das. Bei jeder
  /// Änderung, die aufs Handy kommt, erhöhen.
  static const String version = '1.7.0';

  /// Build-Nummer, der Teil nach dem Pluszeichen in `pubspec.yaml`. Wächst mit
  /// jedem Build um 1 (Android nutzt sie als Versionscode).
  static const int build = 8;

  /// Anzeige in der App, z. B. "1.2.0 (3)".
  static String get versionLabel => '$version ($build)';
}
