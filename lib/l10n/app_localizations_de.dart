// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupIntro =>
      'Ein Backup ist eine Datei mit all deinen Daten. Wo sie liegt, entscheidest du: automatisch in einem Ordner oder über das Teilen-Menü. neXart cook lädt nichts hoch.';

  @override
  String get backupCreateTitle => 'Backup erstellen';

  @override
  String get backupIncludeImages => 'Bilder einschließen';

  @override
  String get backupIncludeImagesHint =>
      'Rezept- und Personenfotos. Ohne Bilder wird die Datei deutlich kleiner.';

  @override
  String get backupFormat => 'Format';

  @override
  String get backupFormatCompressed => 'Komprimiert (.json.gz)';

  @override
  String get backupFormatReadable => 'Lesbar (.json)';

  @override
  String get backupFormatHintCompressed => 'Kleine Datei, empfohlen.';

  @override
  String get backupFormatHintReadable =>
      'Reiner Text (JSON), mit jedem Texteditor lesbar.';

  @override
  String get backupFormatEncryptedNote =>
      'Verschlüsselte Backups sind immer komprimiert.';

  @override
  String get backupEncrypt => 'Mit Passwort verschlüsseln';

  @override
  String get backupEncryptHint =>
      'AES-256-GCM. Das Passwort wird nirgends gespeichert.';

  @override
  String get backupPassword => 'Passwort';

  @override
  String get backupPasswordRepeat => 'Passwort wiederholen';

  @override
  String get backupPasswordShow => 'Passwort anzeigen';

  @override
  String get backupPasswordHide => 'Passwort verbergen';

  @override
  String backupPasswordTooShort(int min) {
    return 'Das Passwort braucht mindestens $min Zeichen.';
  }

  @override
  String get backupPasswordMismatch => 'Die Passwörter stimmen nicht überein.';

  @override
  String get backupPasswordWarning =>
      'Ohne das Passwort ist das Backup nicht wiederherstellbar. Bewahre es sicher auf – es kann nicht zurückgesetzt werden.';

  @override
  String get backupCreateButton => 'Backup erstellen und teilen';

  @override
  String get backupCreating => 'Backup wird erstellt …';

  @override
  String get backupCreatedTitle => 'Backup erstellt';

  @override
  String backupCreatedFile(String name) {
    return 'Datei: $name';
  }

  @override
  String backupCreatedSize(String size) {
    return 'Größe: $size';
  }

  @override
  String get backupCreatedHint =>
      'Hast du das Teilen-Menü geschlossen, ohne die Datei zu speichern? Dann teile sie noch einmal.';

  @override
  String get backupShareAgain => 'Erneut teilen';

  @override
  String get backupShareFailed =>
      'Das Backup wurde erstellt, konnte aber nicht über das Teilen-Menü weitergegeben werden. Bitte versuche es noch einmal.';

  @override
  String get backupShareSubject => 'neXart cook Backup';

  @override
  String backupCountRecipes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte',
      one: '1 Rezept',
    );
    return '$_temp0';
  }

  @override
  String backupCountPersons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '1 Person',
    );
    return '$_temp0';
  }

  @override
  String backupCountPlanEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge im Wochenplan',
      one: '1 Eintrag im Wochenplan',
    );
    return '$_temp0';
  }

  @override
  String backupCountImages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bilder',
      one: '1 Bild',
    );
    return '$_temp0';
  }

  @override
  String backupCountShopping(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count manuelle Einkaufsartikel',
      one: '1 manueller Einkaufsartikel',
    );
    return '$_temp0';
  }

  @override
  String backupCountPantry(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zutaten im Vorrat',
      one: '1 Zutat im Vorrat',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreTitle => 'Wiederherstellen';

  @override
  String get backupRestoreIntro =>
      'Wähle eine Backup-Datei: lesbar (.json), komprimiert (.json.gz) oder verschlüsselt. Die Art wird am Inhalt erkannt, nicht am Dateinamen.';

  @override
  String get backupPickFile => 'Backup-Datei auswählen';

  @override
  String get backupReading => 'Backup wird gelesen …';

  @override
  String get backupPasswordDialogTitle => 'Passwort eingeben';

  @override
  String get backupPasswordDialogMessage =>
      'Dieses Backup ist verschlüsselt. Gib das Passwort ein, mit dem es erstellt wurde.';

  @override
  String get backupPasswordUnlock => 'Entschlüsseln';

  @override
  String get backupPreviewTitle => 'Das enthält das Backup';

  @override
  String backupPreviewFile(String name) {
    return 'Datei: $name';
  }

  @override
  String get backupKindJson => 'lesbares JSON';

  @override
  String get backupKindGzip => 'komprimiert (GZip)';

  @override
  String get backupKindEncrypted => 'verschlüsselt';

  @override
  String backupPreviewKind(String kind) {
    return 'Erkannt als: $kind';
  }

  @override
  String get backupReplaceWarningTitle => 'Die aktuellen Daten werden ersetzt';

  @override
  String get backupReplaceWarning =>
      'Alle Rezepte, Wochenpläne, Personen, Einkaufslisten, Vorräte und Einstellungen, die jetzt in der App sind, werden durch den Inhalt dieses Backups ersetzt. Das lässt sich nicht rückgängig machen. Tipp: Erstelle vorher ein Backup des aktuellen Stands.';

  @override
  String get backupReplaceButton => 'Daten ersetzen';

  @override
  String get backupConfirmTitle => 'Aktuelle Daten ersetzen?';

  @override
  String get backupConfirmMessage =>
      'Die Daten in der App werden durch das Backup ersetzt. Das kann nicht rückgängig gemacht werden.';

  @override
  String get backupConfirmButton => 'Jetzt ersetzen';

  @override
  String get backupRestoring => 'Daten werden wiederhergestellt …';

  @override
  String get backupRestoreDoneTitle => 'Wiederherstellung abgeschlossen';

  @override
  String get backupRestoreDoneMessage =>
      'Deine Daten wurden aus dem Backup geladen.';

  @override
  String get backupRestoreDoneSnack => 'Backup wiederhergestellt.';

  @override
  String get backupUnchanged => 'Deine bisherigen Daten sind unverändert.';

  @override
  String get backupReloadFailed =>
      'Die Daten wurden wiederhergestellt, konnten aber nicht neu geladen werden. Bitte starte die App neu.';

  @override
  String get backupReadFailedTitle => 'Das Backup konnte nicht gelesen werden';

  @override
  String get backupCreateFailedTitle =>
      'Das Backup konnte nicht erstellt werden';

  @override
  String get backupRestoreFailedTitle => 'Wiederherstellung fehlgeschlagen';

  @override
  String get autoBackupTitle => 'Automatische Sicherung';

  @override
  String get autoBackupIntro =>
      'Beim Öffnen und Verlassen sichert die App in einen Ordner auf diesem Handy, wenn sich etwas geändert hat. Die letzten 7 Sicherungen bleiben. Sie sind nicht verschlüsselt.';

  @override
  String get autoBackupEnable => 'Automatisch sichern';

  @override
  String get autoBackupDaily => 'Täglich';

  @override
  String get autoBackupWeekly => 'Wöchentlich';

  @override
  String get autoBackupFolder => 'Ordner für die Sicherungen';

  @override
  String get autoBackupNoFolder => 'Noch kein Ordner';

  @override
  String get autoBackupChangeFolder => 'Ändern';

  @override
  String get autoBackupNow => 'Jetzt sichern';

  @override
  String get autoBackupNever => 'Noch nichts gesichert.';

  @override
  String autoBackupLast(String time) {
    return 'Zuletzt gesichert: $time';
  }

  @override
  String get autoBackupSaved => 'Gesichert.';

  @override
  String get autoBackupUnchanged =>
      'Seit der letzten Sicherung hat sich nichts geändert.';

  @override
  String get autoBackupFolderGone =>
      'Der Ordner ist nicht mehr erreichbar. Wähle ihn neu.';

  @override
  String get autoBackupFailed =>
      'Die letzte Sicherung hat nicht geklappt. Prüfe den Speicherplatz und den Ordner.';

  @override
  String get autoBackupPickFailed => 'Die Ordnerauswahl ist nicht verfügbar.';

  @override
  String get autoBackupExisting => 'Sicherungen im Ordner';

  @override
  String get autoBackupRestore => 'Zurückholen';

  @override
  String autoBackupRestoreTitle(String time) {
    return 'Stand vom $time zurückholen?';
  }

  @override
  String get autoBackupRestoreNote =>
      'Alle Daten in der App werden durch diesen Stand ersetzt. Der jetzige Stand wird vorher gesichert, du kannst also zurück.';

  @override
  String get autoBackupSafetyFailed =>
      'Der jetzige Stand ließ sich nicht sichern. Es wurde nichts geändert.';

  @override
  String get bringSendButton => 'An Bring! senden';

  @override
  String get bringConnectTitle => 'Mit Bring! verbinden';

  @override
  String get bringConnectIntro =>
      'Melde dich mit deinem Bring!-Konto an. E-Mail und Passwort gehen nur an Bring! (api.getbring.com).';

  @override
  String get bringConnectGoogleHint =>
      'Hast du dein Konto über Google oder Apple angelegt, lege zuerst in der Bring!-App ein Passwort fest.';

  @override
  String get bringEmailLabel => 'E-Mail';

  @override
  String get bringPasswordLabel => 'Passwort';

  @override
  String get bringShowPassword => 'Passwort anzeigen';

  @override
  String get bringHidePassword => 'Passwort verbergen';

  @override
  String get bringFieldRequired => 'Bitte ausfüllen.';

  @override
  String get bringConnectAction => 'Anmelden';

  @override
  String get bringConnecting => 'Melde an …';

  @override
  String get bringListsTitle => 'Bring!-Liste wählen';

  @override
  String get bringListsHint => 'In diese Liste legt neXart cook die Artikel.';

  @override
  String get bringListsLoading => 'Lade Listen …';

  @override
  String get bringListsEmpty =>
      'In deinem Bring!-Konto wurde keine Liste gefunden. Lege in der Bring!-App eine Liste an.';

  @override
  String bringSending(String list) {
    return 'Sende an Bring! („$list“) …';
  }

  @override
  String bringSent(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel',
      one: '1 Artikel',
    );
    return '$_temp0 an Bring! gesendet („$list“).';
  }

  @override
  String get bringSendFailedTitle => 'Senden an Bring! fehlgeschlagen';

  @override
  String get bringShareInstead => 'Stattdessen teilen';

  @override
  String get bringErrorInvalidCredentials =>
      'E-Mail oder Passwort stimmen nicht. Prüfe beides in der Bring!-App.';

  @override
  String get bringErrorInvalidEmail => 'Die E-Mail-Adresse ist ungültig.';

  @override
  String get bringErrorAuthExpired =>
      'Die Anmeldung bei Bring! ist abgelaufen. Bitte melde dich neu an.';

  @override
  String get bringErrorOffline =>
      'Keine Internetverbindung. Bring! ist nur mit Netz erreichbar.';

  @override
  String get bringErrorTimeout =>
      'Bring! antwortet nicht. Versuche es später noch einmal.';

  @override
  String get bringErrorSecure =>
      'Die sichere Verbindung zu Bring! ist fehlgeschlagen. Prüfe Datum und Uhrzeit deines Geräts und das Netzwerk.';

  @override
  String get bringErrorRateLimited =>
      'Zu viele Anfragen an Bring!. Warte kurz und versuche es erneut.';

  @override
  String get bringErrorServer =>
      'Bring! hat gerade ein Problem. Versuche es später noch einmal.';

  @override
  String get bringErrorUnexpected =>
      'Bring! hat die Anfrage nicht angenommen. Vielleicht hat Bring! seine Schnittstelle geändert. Du kannst die Liste stattdessen über das Teilen-Menü schicken.';

  @override
  String bringErrorUnexpectedCode(int code) {
    return 'Bring! hat die Anfrage nicht angenommen (Fehlercode $code). Vielleicht hat Bring! seine Schnittstelle geändert. Du kannst die Liste stattdessen über das Teilen-Menü schicken.';
  }

  @override
  String get bringSettingsTitle => 'Bring!';

  @override
  String get bringSettingsIntro =>
      'Schicke deine Einkaufsliste mit einem Tipp in eine Bring!-Liste. Du meldest dich einmal mit deinem Bring!-Konto an, danach bleibt die Verbindung bestehen. Bring! wird nur auf deine Aktion hin angesprochen.';

  @override
  String bringSettingsConnectedAs(String email) {
    return 'Verbunden als $email';
  }

  @override
  String bringSettingsList(String list) {
    return 'Liste: $list';
  }

  @override
  String get bringSettingsNoList => 'Noch keine Liste gewählt.';

  @override
  String get bringSettingsConnect => 'Mit Bring! verbinden';

  @override
  String get bringSettingsChooseList => 'Liste wählen';

  @override
  String get bringSettingsDisconnect => 'Abmelden';

  @override
  String get bringDisconnectTitle => 'Von Bring! abmelden?';

  @override
  String get bringDisconnectMessage =>
      'Das Konto wird von diesem Gerät entfernt. Deine Bring!-Listen bleiben unverändert.';

  @override
  String get bringDisconnected => 'Von Bring! abgemeldet.';

  @override
  String get bringRememberLabel => 'Verbunden bleiben';

  @override
  String get bringRememberHint =>
      'Das Passwort wird verschlüsselt auf diesem Gerät gespeichert (nicht in Backups), damit die Verbindung nie abreißt. Du kannst es jederzeit in den Einstellungen entfernen.';

  @override
  String get bringChangeListShort => 'Liste ändern';

  @override
  String get bringSettingsPasswordStored =>
      'Verbunden bleiben: Das Passwort ist verschlüsselt auf diesem Gerät gespeichert.';

  @override
  String get bringSettingsPasswordNotStored =>
      'Das Passwort ist nicht gespeichert. Läuft die Anmeldung irgendwann ab, musst du dich neu anmelden.';

  @override
  String get bringSettingsForgetPassword => 'Passwort entfernen';

  @override
  String get bringPasswordForgotten =>
      'Passwort entfernt. Die Verbindung bleibt, bis Bring! die Anmeldung beendet.';

  @override
  String get bringCompareMenu => 'Mit Bring! abgleichen';

  @override
  String get bringCompareButton => 'Abgleichen';

  @override
  String get bringCompareTitle => 'Bring!-Abgleich';

  @override
  String bringCompareList(String list) {
    return 'Bring!-Liste „$list“';
  }

  @override
  String get bringCompareSynced => 'Beide Listen passen zusammen.';

  @override
  String bringCompareMissing(int count) {
    return 'Fehlt in Bring! ($count)';
  }

  @override
  String get bringCompareSend => 'An Bring! senden';

  @override
  String bringCompareDone(int count) {
    return 'In Bring! schon erledigt ($count)';
  }

  @override
  String get bringCompareCheck => 'Hier abhaken';

  @override
  String bringCompareOnly(int count) {
    return 'Nur in Bring! ($count)';
  }

  @override
  String get bringCompareTake => 'In meine Liste übernehmen';

  @override
  String bringCompareBoth(int count) {
    return 'Auf beiden Listen ($count)';
  }

  @override
  String bringCompareChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel abgehakt.',
      one: '1 Artikel abgehakt.',
    );
    return '$_temp0';
  }

  @override
  String bringCompareTaken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel übernommen.',
      one: '1 Artikel übernommen.',
    );
    return '$_temp0';
  }

  @override
  String get appName => 'neXart cook';

  @override
  String get navRecipes => 'Rezepte';

  @override
  String get navPlan => 'Plan';

  @override
  String get navShopping => 'Einkauf';

  @override
  String get navHousehold => 'Haushalt';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get actionSave => 'Speichern';

  @override
  String get actionCancel => 'Abbrechen';

  @override
  String get actionDelete => 'Löschen';

  @override
  String get actionEdit => 'Bearbeiten';

  @override
  String get actionClose => 'Schließen';

  @override
  String get actionOk => 'OK';

  @override
  String get actionBack => 'Zurück';

  @override
  String get actionNext => 'Weiter';

  @override
  String get actionAdd => 'Hinzufügen';

  @override
  String get actionDone => 'Fertig';

  @override
  String get actionRetry => 'Erneut versuchen';

  @override
  String get actionShare => 'Teilen';

  @override
  String get actionContinue => 'Fortsetzen';

  @override
  String get actionUndo => 'Rückgängig';

  @override
  String get actionSearch => 'Suchen';

  @override
  String get actionRemove => 'Entfernen';

  @override
  String get actionApply => 'Übernehmen';

  @override
  String get actionReset => 'Zurücksetzen';

  @override
  String get actionCopy => 'Kopieren';

  @override
  String get actionOpen => 'Öffnen';

  @override
  String get actionImport => 'Importieren';

  @override
  String get actionExport => 'Exportieren';

  @override
  String get actionConfirm => 'Bestätigen';

  @override
  String get actionYes => 'Ja';

  @override
  String get actionNo => 'Nein';

  @override
  String get actionSelect => 'Auswählen';

  @override
  String get actionMore => 'Mehr';

  @override
  String get actionClear => 'Leeren';

  @override
  String get actionPaste => 'Einfügen';

  @override
  String get actionDiscard => 'Verwerfen';

  @override
  String get commonLoading => 'Wird geladen …';

  @override
  String get commonOptional => 'optional';

  @override
  String get commonNone => 'Keine';

  @override
  String get commonAll => 'Alle';

  @override
  String get commonToday => 'Heute';

  @override
  String get commonTomorrow => 'Morgen';

  @override
  String get commonYesterday => 'Gestern';

  @override
  String get commonUnsavedChangesTitle => 'Änderungen verwerfen?';

  @override
  String get commonUnsavedChangesMessage =>
      'Du hast ungespeicherte Änderungen. Wenn du die Seite verlässt, gehen sie verloren.';

  @override
  String get commonKeepEditing => 'Weiter bearbeiten';

  @override
  String get commonDiscardChanges => 'Verwerfen';

  @override
  String get commonSavedSnack => 'Gespeichert.';

  @override
  String get commonDeletedSnack => 'Gelöscht.';

  @override
  String get commonCopiedSnack => 'In die Zwischenablage kopiert.';

  @override
  String durationMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String durationHours(int hours) {
    return '$hours Std.';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds Sek.';
  }

  @override
  String durationClock(String time) {
    return '$time';
  }

  @override
  String get errorGeneric =>
      'Etwas ist schiefgelaufen. Bitte versuche es noch einmal.';

  @override
  String get errorStorage =>
      'Die Daten konnten nicht gespeichert werden. Bitte prüfe den freien Speicherplatz und versuche es erneut.';

  @override
  String get errorStorageFull =>
      'Der Speicher deines Geräts ist voll. Bitte schaffe Platz und versuche es erneut.';

  @override
  String get errorDatabaseTooNew =>
      'Die gespeicherten Daten stammen aus einer neueren Version von neXart cook. Bitte aktualisiere die App.';

  @override
  String get errorDatabaseOpen =>
      'Die Daten konnten nicht geöffnet werden. Starte die App neu. Wenn das Problem bleibt, stelle ein Backup wieder her.';

  @override
  String get errorImage =>
      'Das Bild konnte nicht verarbeitet werden. Bitte wähle ein anderes Bild.';

  @override
  String get errorFileRead => 'Die Datei konnte nicht gelesen werden.';

  @override
  String get errorFileTooLarge => 'Die Datei ist zu groß.';

  @override
  String get errorBackupUnreadable =>
      'Die Backup-Datei ist beschädigt oder unvollständig und kann nicht gelesen werden.';

  @override
  String get errorBackupNotABackup =>
      'Diese Datei ist kein neXart-cook-Backup.';

  @override
  String get errorBackupUnsupportedVersion =>
      'Dieses Backup stammt aus einer nicht unterstützten Version. Bitte aktualisiere die App.';

  @override
  String get errorBackupPasswordRequired =>
      'Dieses Backup ist verschlüsselt. Bitte gib das Passwort ein.';

  @override
  String get errorBackupWrongPassword =>
      'Das Passwort ist falsch, oder das Backup wurde verändert.';

  @override
  String get errorBackupInvalidData =>
      'Das Backup enthält ungültige oder widersprüchliche Daten. Es wurde nichts verändert.';

  @override
  String get errorExchangeUnreadable =>
      'Die Rezeptdatei kann nicht gelesen werden.';

  @override
  String get errorExchangeNotARecipeFile =>
      'Diese Datei enthält keine neXart-cook-Rezepte.';

  @override
  String get errorExchangeUnsupportedVersion =>
      'Diese Rezeptdatei stammt aus einer nicht unterstützten Version.';

  @override
  String get errorExchangeEncrypted =>
      'Verschlüsselte Dateien sind nur für Backups möglich. Bitte importiere sie unter Einstellungen > Backup.';

  @override
  String get errorWebOffline =>
      'Keine Internetverbindung. Du kannst das Rezept stattdessen als Text einfügen oder manuell erfassen.';

  @override
  String get errorWebTimeout =>
      'Die Webseite antwortet nicht. Bitte versuche es später noch einmal.';

  @override
  String get errorWebInvalidUrl => 'Das ist keine gültige Webadresse.';

  @override
  String errorWebHttp(int code) {
    return 'Die Webseite konnte nicht geladen werden (Fehler $code).';
  }

  @override
  String get errorWebTooLarge => 'Die Webseite ist zu groß für den Import.';

  @override
  String get errorWebNotHtml => 'Unter dieser Adresse liegt keine Webseite.';

  @override
  String get errorWebSecure =>
      'Die sichere Verbindung zur Webseite ist fehlgeschlagen.';

  @override
  String get errorPdfEncrypted =>
      'Dieses PDF ist passwortgeschützt und kann nicht gelesen werden.';

  @override
  String get errorPdfNoText =>
      'In diesem PDF wurde kein Text gefunden. Es besteht vermutlich nur aus Bildern. Fotografiere das Rezept stattdessen ab.';

  @override
  String get errorPdfInvalid => 'Diese Datei ist kein lesbares PDF.';

  @override
  String get errorOcrUnavailable =>
      'Die Texterkennung ist auf diesem Gerät nicht verfügbar.';

  @override
  String get errorOcrFailed =>
      'Die Texterkennung ist fehlgeschlagen. Bitte versuche es mit einem schärferen Foto.';

  @override
  String get errorOcrNoText => 'Im Foto wurde kein Text erkannt.';

  @override
  String get errorImportEmpty => 'Es wurde kein Text zum Importieren gefunden.';

  @override
  String get errorRecipeInvalid =>
      'Das Rezept enthält Fehler und kann so nicht gespeichert werden.';

  @override
  String get shellResumeCooking => 'Kochen fortsetzen';

  @override
  String shellResumeCookingSubtitle(String recipe, int step, int total) {
    return '$recipe · Schritt $step von $total';
  }

  @override
  String get shellStartupError => 'neXart cook konnte nicht gestartet werden.';

  @override
  String get semanticsTimerTape => 'Klebeband-Dekoration';

  @override
  String get navHome => 'Start';

  @override
  String get navMore => 'Mehr';

  @override
  String get cookingScreenLabel => 'Kochmodus';

  @override
  String cookingStepOf(int step, int total) {
    return 'Schritt $step von $total';
  }

  @override
  String get cookingProgressLabel => 'Kochfortschritt';

  @override
  String cookingProgressValue(int percent) {
    return '$percent %';
  }

  @override
  String get cookingMinimize => 'Minimieren – Kochen läuft weiter';

  @override
  String get cookingMenuTooltip => 'Kochmodus-Menü';

  @override
  String get cookingMenuServings => 'Portionen ändern';

  @override
  String get cookingMenuPause => 'Kochvorgang pausieren';

  @override
  String get cookingMenuResume => 'Kochvorgang fortsetzen';

  @override
  String get cookingMenuOverview => 'Schrittübersicht';

  @override
  String get cookingMenuCancel => 'Kochvorgang beenden';

  @override
  String get cookingQuickTapHint => 'Tippen für den nächsten Schritt';

  @override
  String get cookingNextStepSemantics => 'Zum nächsten Schritt';

  @override
  String get cookingLastStepHint =>
      'Letzter Schritt – tippe unten auf „Fertig“, um abzuschließen.';

  @override
  String get cookingIngredientsTitle => 'Zutaten für diesen Schritt';

  @override
  String get cookingTimerTitle => 'Timer';

  @override
  String get cookingTimerStart => 'Timer starten';

  @override
  String get cookingTimerPause => 'Pause';

  @override
  String get cookingTimerResume => 'Fortsetzen';

  @override
  String get cookingTimerReset => 'Zurücksetzen';

  @override
  String get cookingTimerPlusMinute => '+1 Min.';

  @override
  String get cookingTimerPlusMinuteSemantics => 'Eine Minute hinzufügen';

  @override
  String get cookingTimerRestart => 'Neu starten';

  @override
  String get cookingTimerStatusIdle => 'Bereit';

  @override
  String get cookingTimerStatusRunning => 'Läuft';

  @override
  String get cookingTimerStatusPaused => 'Pausiert';

  @override
  String get cookingTimerStatusFinished => 'Abgelaufen';

  @override
  String get cookingTimerExpiredConfirm => 'Abgelaufen – bestätigen';

  @override
  String cookingTimerRemaining(String time) {
    return 'Restzeit $time';
  }

  @override
  String get cookingTimerBarLabel => 'Weitere Timer';

  @override
  String cookingTimerChipStep(int step) {
    return 'Schritt $step';
  }

  @override
  String cookingTimerChipJump(int step) {
    return 'Zu Schritt $step springen';
  }

  @override
  String get cookingPausedLabel => 'Pausiert';

  @override
  String get cookingPausedTitle => 'Kochvorgang pausiert';

  @override
  String get cookingPausedMessage =>
      'Laufende Timer stehen still, bis du fortsetzt.';

  @override
  String get cookingAlertTitle => 'Timer abgelaufen!';

  @override
  String cookingAlertMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weitere Timer warten auf Bestätigung',
      one: '1 weiterer Timer wartet auf Bestätigung',
    );
    return '$_temp0';
  }

  @override
  String cookingAlertSemantics(int step, String text) {
    return 'Timer abgelaufen. Schritt $step: $text';
  }

  @override
  String get cookingOverviewTitle => 'Schritte';

  @override
  String get cookingOverviewDone => 'Erledigt';

  @override
  String get cookingOverviewCurrent => 'Aktueller Schritt';

  @override
  String get cookingOverviewUpcoming => 'Noch offen';

  @override
  String cookingOverviewTimerIdle(String duration) {
    return 'Timer $duration';
  }

  @override
  String cookingOverviewTimerRunning(String time) {
    return 'Timer läuft · $time';
  }

  @override
  String cookingOverviewTimerPaused(String time) {
    return 'Timer pausiert · $time';
  }

  @override
  String get cookingOverviewTimerFinished => 'Timer abgelaufen';

  @override
  String get cookingServingsTitle => 'Menge anpassen';

  @override
  String get cookingServingsQuestion => 'Wie viel möchtest du kochen?';

  @override
  String cookingServingsRecipeYield(String amount) {
    return 'Das Rezept ergibt $amount.';
  }

  @override
  String get cookingServingsLess => 'Weniger';

  @override
  String get cookingServingsMore => 'Mehr';

  @override
  String cookingServingsCurrent(String amount) {
    return 'Menge: $amount';
  }

  @override
  String get cookingStartTitle => 'Kochen starten';

  @override
  String get cookingStartConfirm => 'Kochen starten';

  @override
  String get cookingNoStepsTitle => 'Keine Zubereitungsschritte';

  @override
  String cookingNoStepsMessage(String recipe) {
    return '„$recipe“ hat noch keine Schritte. Ergänze zuerst die Zubereitung im Rezept, dann kannst du Schritt für Schritt kochen.';
  }

  @override
  String get cookingRunningTitle => 'Es läuft bereits ein Kochvorgang';

  @override
  String cookingRunningMessage(
    String current,
    int step,
    int total,
    String recipe,
  ) {
    return 'Du kochst gerade „$current“ (Schritt $step von $total). Wenn du „$recipe“ neu startest, gehen Fortschritt und Timer des laufenden Kochvorgangs verloren.';
  }

  @override
  String get cookingRunningContinue => 'Aktuellen fortsetzen';

  @override
  String get cookingRunningRestart => 'Verwerfen und neu starten';

  @override
  String get cookingCancelTitle => 'Kochvorgang beenden?';

  @override
  String cookingCancelMessage(String recipe) {
    return 'Fortschritt und alle Timer von „$recipe“ werden verworfen. Das Rezept wird nicht als gekocht vermerkt.';
  }

  @override
  String get cookingCancelConfirm => 'Beenden';

  @override
  String get cookingFinishTitle => 'Guten Appetit!';

  @override
  String cookingFinishMessage(String recipe) {
    return '„$recipe“ ist fertig und wurde als gekocht vermerkt.';
  }

  @override
  String get cookingFinishBack => 'Zurück zur App';

  @override
  String cookingPantryUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zutaten',
      one: '1 Zutat',
    );
    return 'Vorrat angepasst: $_temp0 abgezogen.';
  }

  @override
  String get cookingPantryUndo => 'Vorrat zurücksetzen';

  @override
  String get cookingPantryRestored => 'Vorrat wiederhergestellt.';

  @override
  String get cookingVoiceOn => 'Sprachsteuerung einschalten';

  @override
  String get cookingVoiceOff => 'Sprachsteuerung ausschalten';

  @override
  String get cookingVoiceHint => 'Sag „weiter“, „zurück“ oder „Timer starten“';

  @override
  String cookingVoiceHeard(String command) {
    return 'Verstanden: $command';
  }

  @override
  String get cookingVoiceNext => 'Weiter';

  @override
  String get cookingVoiceBack => 'Zurück';

  @override
  String get cookingVoiceStartTimer => 'Timer starten';

  @override
  String get cookingVoicePauseTimer => 'Timer anhalten';

  @override
  String get cookingVoiceResumeTimer => 'Timer fortsetzen';

  @override
  String get cookingVoiceAddMinute => 'Plus eine Minute';

  @override
  String get cookingVoiceStopAlarm => 'Alarm aus';

  @override
  String get cookingVoiceUnsupported =>
      'Auf diesem Handy gibt es keine Spracherkennung, die ohne Internet arbeitet.';

  @override
  String get cookingVoicePermission =>
      'Ohne Mikrofon geht die Sprachsteuerung nicht. Erlaube es in den Android-Einstellungen der App.';

  @override
  String get cookingVoiceLanguage =>
      'Das Sprachpaket fehlt noch. Bestätige den Download, den Android anbietet, und schalte die Sprachsteuerung danach noch einmal ein.';

  @override
  String get cookingVoiceFailed =>
      'Die Spracherkennung hat aufgehört. Du kannst sie wieder einschalten.';

  @override
  String get editorTitleNew => 'Neues Rezept';

  @override
  String get editorTitleEdit => 'Rezept bearbeiten';

  @override
  String get editorSectionBasics => 'Grunddaten';

  @override
  String get editorName => 'Name';

  @override
  String get editorNameRequired => 'Bitte gib einen Namen ein.';

  @override
  String get editorDescription => 'Beschreibung (optional)';

  @override
  String get editorSource => 'Quelle (optional)';

  @override
  String get editorSourceHint => 'z. B. Omas Kochbuch oder Webadresse';

  @override
  String get editorImage => 'Bild';

  @override
  String get editorImageNone => 'Noch kein Bild';

  @override
  String get editorImagePreview => 'Rezeptbild';

  @override
  String get editorImageCamera => 'Kamera';

  @override
  String get editorImageGallery => 'Galerie';

  @override
  String get editorImageFile => 'Datei';

  @override
  String get editorImageRemove => 'Bild entfernen';

  @override
  String get editorSectionYield => 'Menge und Dauer';

  @override
  String get editorYieldAmount => 'Menge';

  @override
  String get editorYieldUnit => 'Einheit';

  @override
  String get editorYieldHelp =>
      'Was das Rezept ergibt, z. B. bei TK-Pizza: 2 Stück.';

  @override
  String get editorYieldInvalid => 'Bitte eine Menge größer als 0 eingeben.';

  @override
  String get editorScaling => 'Skalierung';

  @override
  String get editorDuration => 'Dauer in Minuten (optional)';

  @override
  String editorDurationDerived(String duration) {
    return 'Leer lassen, um die Summe der Timer zu nutzen: $duration.';
  }

  @override
  String get editorDurationNoTimers =>
      'Leer lassen: Ohne Timer in den Schritten wird keine Dauer angezeigt.';

  @override
  String get editorTags => 'Tags';

  @override
  String get editorTagInput => 'Tag hinzufügen';

  @override
  String get editorTagAdd => 'Tag übernehmen';

  @override
  String editorTagRemove(String tag) {
    return 'Tag $tag entfernen';
  }

  @override
  String get editorTagSuggestions => 'Vorhandene Tags';

  @override
  String get editorDiets => 'Ernährungsformen';

  @override
  String get editorDietsHelp =>
      'Welche Ernährungsformen erfüllt dieses Rezept?';

  @override
  String get editorNotes => 'Notizen (optional)';

  @override
  String get editorIngredients => 'Zutaten';

  @override
  String editorIngredientNumber(int number) {
    return 'Zutat $number';
  }

  @override
  String get editorIngredientUnnamed => 'Zutat ohne Namen';

  @override
  String get editorIngredientName => 'Name der Zutat';

  @override
  String get editorIngredientAmount => 'Menge';

  @override
  String get editorIngredientUnit => 'Einheit';

  @override
  String get editorIngredientCategory => 'Warengruppe';

  @override
  String get editorIngredientNote => 'Notiz (optional)';

  @override
  String get editorIngredientAdd => 'Zutat hinzufügen';

  @override
  String get editorIngredientsEmpty =>
      'Noch keine Zutaten. Füge die erste Zutat hinzu.';

  @override
  String get editorIngredientDelete => 'Zutat löschen';

  @override
  String editorIngredientDeleted(String name) {
    return 'Zutat „$name“ gelöscht.';
  }

  @override
  String get editorMissingAmount =>
      'Menge prüfen: Beim Import wurde keine Menge erkannt.';

  @override
  String editorRowActions(String label) {
    return 'Aktionen für $label';
  }

  @override
  String get editorMoveUp => 'Nach oben';

  @override
  String get editorMoveDown => 'Nach unten';

  @override
  String get editorConversion => 'Umrechnung (optional)';

  @override
  String get editorConversionHelp =>
      'Nur nötig, wenn Schritte eine andere Einheit nutzen als die Zutatenliste, z. B. 1 Zehe = 5 g.';

  @override
  String get editorConversionUnit => '1 Einheit entspricht';

  @override
  String get editorConversionGrams => 'Gramm';

  @override
  String get editorConversionAdd => 'Umrechnung hinzufügen';

  @override
  String get editorConversionRemove => 'Umrechnung entfernen';

  @override
  String get editorSteps => 'Zubereitungsschritte';

  @override
  String editorStepNumber(int number) {
    return 'Schritt $number';
  }

  @override
  String get editorStepText => 'Was ist zu tun?';

  @override
  String get editorStepTimer => 'Timer (optional)';

  @override
  String get editorStepMinutes => 'Min.';

  @override
  String get editorStepSeconds => 'Sek.';

  @override
  String get editorStepAdd => 'Schritt hinzufügen';

  @override
  String get editorStepsEmpty =>
      'Noch keine Schritte. Füge den ersten Schritt hinzu.';

  @override
  String get editorStepDelete => 'Schritt löschen';

  @override
  String get editorStepDeleted => 'Schritt gelöscht.';

  @override
  String get editorStepIngredients => 'Zutaten in diesem Schritt';

  @override
  String get editorStepIngredientsEmpty => 'Keine Zutaten in diesem Schritt.';

  @override
  String get editorStepAddIngredient => 'Zutat aus dem Rezept hinzufügen';

  @override
  String get editorStepPickTitle => 'Zutat auswählen';

  @override
  String get editorStepPickHint =>
      'Zur Auswahl stehen nur die Zutaten dieses Rezepts.';

  @override
  String editorStepPickOpen(String quantity) {
    return 'noch $quantity offen';
  }

  @override
  String get editorStepPickDone => 'vollständig verbraucht';

  @override
  String get editorStepPickAllAdded =>
      'Alle Zutaten des Rezepts sind schon in diesem Schritt.';

  @override
  String get editorStepNeedIngredients =>
      'Lege zuerst Zutaten an, um sie Schritten zuzuordnen.';

  @override
  String editorUseRemove(String name) {
    return '$name aus diesem Schritt entfernen';
  }

  @override
  String get editorUseAmount => 'Menge';

  @override
  String get editorUseUnit => 'Einheit';

  @override
  String get editorConsumptionTitle => 'Zutatenverbrauch';

  @override
  String get editorConsumptionIntro =>
      'Jede Zutat soll in den Schritten genau einmal vollständig verbraucht werden. Hier siehst du live, wie es gerade aussieht.';

  @override
  String get editorConsumptionNoIngredients =>
      'Füge Zutaten hinzu, um den Verbrauch zu prüfen.';

  @override
  String get editorConsumptionExact => 'Vollständig verbraucht';

  @override
  String get editorConsumptionUnder => 'Zu wenig verbraucht';

  @override
  String get editorConsumptionOver => 'Zu viel verbraucht';

  @override
  String get editorConsumptionUnused => 'Nicht verwendet';

  @override
  String editorConsumptionAmounts(String planned, String actual) {
    return 'Soll $planned · Ist $actual';
  }

  @override
  String get editorConsumptionAllOk =>
      'Alle Zutaten werden vollständig verbraucht.';

  @override
  String get editorConsumptionBlocked =>
      'Diese Fehler verhindern das Speichern:';

  @override
  String get editorConsumptionWarnings =>
      'Das Rezept kann trotzdem gespeichert werden. Nicht oder nur teilweise verbrauchte Zutaten führen aber zu Abweichungen bei Bestand und Einkaufsliste.';

  @override
  String get editorAutoAssign => 'Automatisch zuordnen';

  @override
  String get editorAutoAssignHelp =>
      'Ordnet noch nicht verbrauchte Mengen passenden Schritten zu. Du kannst alles danach ändern.';

  @override
  String get editorAutoAssignDone =>
      'Zuordnung vorgeschlagen. Bitte prüfe die Schritte.';

  @override
  String get editorAutoAssignNothing => 'Es gibt nichts zuzuordnen.';

  @override
  String get editorAutoAssignNeedSteps => 'Lege zuerst Schritte an.';

  @override
  String editorStatusErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
    );
    return '$_temp0';
  }

  @override
  String editorStatusWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hinweise',
      one: '1 Hinweis',
    );
    return '$_temp0';
  }

  @override
  String get editorStatusOk => 'Alles in Ordnung';

  @override
  String get editorStatusShow => 'Zum Zutatenverbrauch springen';

  @override
  String editorSaveBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Speichern nicht möglich: Bitte behebe zuerst die $count Fehler.',
      one: 'Speichern nicht möglich: Bitte behebe zuerst den Fehler.',
    );
    return '$_temp0';
  }

  @override
  String editorSaved(String name) {
    return 'Rezept „$name“ gespeichert.';
  }

  @override
  String get editorImportTitle => 'Bitte prüfen';

  @override
  String get editorImportIntro =>
      'Dieses Rezept wurde automatisch erkannt. Prüfe die Angaben, bevor du speicherst.';

  @override
  String get editorImportTitleNotFound =>
      'Der Rezeptname wurde nicht erkannt. Bitte trage ihn ein.';

  @override
  String get editorImportNoIngredients =>
      'Es wurden keine Zutaten erkannt. Bitte ergänze sie.';

  @override
  String get editorImportNoSteps =>
      'Es wurden keine Zubereitungsschritte erkannt. Bitte ergänze sie.';

  @override
  String get editorImportYieldNotFound =>
      'Die Menge wurde nicht erkannt. Es wurden 2 Portionen angenommen, bitte prüfen.';

  @override
  String editorImportAmountMissing(String name) {
    return 'Bei „$name“ wurde keine Menge erkannt. Bitte trage sie ein.';
  }

  @override
  String get editorImportTruncated =>
      'Der Text war sehr lang und wurde gekürzt. Prüfe, ob alles dabei ist.';

  @override
  String get editorImportPartial =>
      'Das Rezept konnte nur teilweise erkannt werden. Bitte prüfe alle Angaben sorgfältig.';

  @override
  String get editorIssueMissingName => 'Das Rezept braucht einen Namen.';

  @override
  String get editorIssueInvalidYield =>
      'Die Menge des Rezepts muss größer als 0 sein und eine gültige Einheit haben.';

  @override
  String get editorIssueIngredientMissingName => 'Eine Zutat hat keinen Namen.';

  @override
  String editorIssueIngredientInvalidAmount(String name) {
    return '„$name“ braucht eine Menge größer als 0.';
  }

  @override
  String editorIssueIngredientInvalidUnit(String name) {
    return '„$name“ hat keine gültige Einheit.';
  }

  @override
  String editorIssueDuplicateIngredient(String name) {
    return 'Die Zutat „$name“ ist doppelt vorhanden. Bitte lösche sie und lege sie neu an.';
  }

  @override
  String editorIssueStepEmptyText(int step) {
    return 'Schritt $step hat keinen Text.';
  }

  @override
  String editorIssueStepInvalidTimer(int step) {
    return 'Der Timer in Schritt $step muss länger als 0 Sekunden dauern.';
  }

  @override
  String editorIssueStepUnknownIngredient(int step) {
    return 'Schritt $step verwendet eine Zutat, die es im Rezept nicht gibt.';
  }

  @override
  String editorIssueStepInvalidUseAmount(int step, String name) {
    return 'Schritt $step: Bei „$name“ fehlt eine gültige Menge.';
  }

  @override
  String editorIssueStepInvalidUseUnit(int step, String name) {
    return 'Schritt $step: Bei „$name“ ist die Einheit ungültig.';
  }

  @override
  String editorIssueStepIncompatibleUnit(
    int step,
    String name,
    String expected,
    String actual,
  ) {
    return 'Schritt $step: „$name“ steht in der Zutatenliste mit $expected. $actual lässt sich damit nicht verrechnen. Wähle eine passende Einheit oder hinterlege bei der Zutat eine Umrechnung.';
  }

  @override
  String editorIssueOverused(String name, String actual, String expected) {
    return '„$name“: In den Schritten werden $actual verbraucht, im Rezept sind aber nur $expected angegeben.';
  }

  @override
  String editorIssueUnderused(String name, String expected, String actual) {
    return '„$name“: Von $expected werden in den Schritten erst $actual verbraucht.';
  }

  @override
  String editorIssueUnused(String name) {
    return '„$name“ wird in keinem Schritt verwendet.';
  }

  @override
  String get editorFieldRequired => 'Pflichtfeld';

  @override
  String get editorAmountInvalid => 'Zahl größer als 0 eingeben';

  @override
  String get editorIngredientDetails => 'Warengruppe, Notiz, Umrechnung';

  @override
  String get editorDurationSuffix => 'Min.';

  @override
  String get homeToday => 'Heute';

  @override
  String get homeNextMeal => 'Als Nächstes';

  @override
  String homeNextMealWhen(String day, String slot) {
    return '$day, $slot';
  }

  @override
  String get homeNothingPlannedToday => 'Für heute ist noch nichts geplant.';

  @override
  String get homePlanMeal => 'Mahlzeit planen';

  @override
  String get homeSlotEmpty => 'Nichts geplant';

  @override
  String get homeCook => 'Kochen';

  @override
  String homeEntryLine(String recipe, String quantity) {
    return '$recipe · $quantity';
  }

  @override
  String homeWeekTitle(int week) {
    return 'Woche $week';
  }

  @override
  String homeWeekProgress(int planned, int total) {
    return '$planned von $total Mahlzeiten geplant';
  }

  @override
  String homeDaySemantics(String day, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten geplant',
      one: 'eine Mahlzeit geplant',
      zero: 'nichts geplant',
    );
    return '$day: $_temp0';
  }

  @override
  String get homeShoppingTitle => 'Einkauf';

  @override
  String homeShoppingOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Artikel offen',
      one: '1 Artikel offen',
      zero: 'Alles besorgt',
    );
    return '$_temp0';
  }

  @override
  String get homeShoppingEmpty =>
      'Die Liste ist leer. Sobald du Mahlzeiten planst, entsteht sie automatisch.';

  @override
  String get homeShoppingOpenList => 'Einkaufsliste öffnen';

  @override
  String get homeRecentTitle => 'Zuletzt gekocht';

  @override
  String get homeRecentEmpty =>
      'Sobald du ein Rezept gekocht hast, erscheint es hier.';

  @override
  String get homeCookingNow => 'Du kochst gerade';

  @override
  String get homeCookingAlert => 'Ein Timer ist abgelaufen';

  @override
  String get homeQuickActions => 'Schnell starten';

  @override
  String get homeAddRecipe => 'Rezept hinzufügen';

  @override
  String get homeImportRecipe => 'Rezept importieren';

  @override
  String get homeFirstRunTitle => 'Willkommen bei neXart cook';

  @override
  String get homeFirstRunMessage =>
      'Lege dein erstes Rezept an oder importiere eines aus Text, PDF, Weblink oder Foto. Danach planst du die Woche und kochst Schritt für Schritt.';

  @override
  String get homeFirstRunButton => 'Erstes Rezept anlegen';

  @override
  String get moreTitle => 'Mehr';

  @override
  String get moreHousehold => 'Haushalt und Personen';

  @override
  String get moreHouseholdSubtitle =>
      'Wer isst mit, was darf nicht auf den Teller?';

  @override
  String get morePantry => 'Vorrat';

  @override
  String get morePantrySubtitle => 'Was du schon zu Hause hast';

  @override
  String get moreImport => 'Rezept importieren';

  @override
  String get moreImportSubtitle =>
      'Aus Text, PDF, Weblink, Foto, Produkt oder Rezeptdatei';

  @override
  String get moreSettings => 'Einstellungen';

  @override
  String get moreSettingsSubtitle => 'Design, Sprache und Kochmodus';

  @override
  String get moreBackup => 'Backup und Wiederherstellung';

  @override
  String get moreBackupSubtitle =>
      'Daten sichern, wiederherstellen und Rezepte austauschen';

  @override
  String get moreAbout => 'Über neXart cook';

  @override
  String get moreAboutSubtitle => 'Version und Lizenzen';

  @override
  String get moreAboutLegalese =>
      'neXart cook arbeitet offline. Deine Daten bleiben auf diesem Gerät. Nur auf deinen Wunsch geht es online: beim Import von einer Webseite und beim Senden der Einkaufsliste an Bring!.';

  @override
  String get homeHeroCommand => 'cat woche.md';

  @override
  String get homeHeroPlan => 'Planen';

  @override
  String get homeHeroShop => 'Einkaufen';

  @override
  String get homeStatMeals => 'Mahlzeiten';

  @override
  String get homeStatShopping => 'Einkauf';

  @override
  String get homeStatPantry => 'Vorrat';

  @override
  String homeStatOpen(int count) {
    return '$count offen';
  }

  @override
  String get homeSectionPlan => 'Planung';

  @override
  String get homeThemeToLight => 'Helles Design';

  @override
  String get homeThemeToDark => 'Dunkles Design';

  @override
  String get homeSlotsLegend => 'Balken: Frühstück, Mittag, Abendbrot';

  @override
  String homeExpiring(String names) {
    return 'Vorrat prüfen: $names';
  }

  @override
  String get householdNameLabel => 'Name des Haushalts';

  @override
  String get householdRenameTooltip => 'Haushalt umbenennen';

  @override
  String get householdRenameTitle => 'Haushalt umbenennen';

  @override
  String get householdNameRequired => 'Bitte gib einen Namen ein.';

  @override
  String get householdPersonsTitle => 'Personen';

  @override
  String get householdAddPerson => 'Person hinzufügen';

  @override
  String get householdEditPerson => 'Person bearbeiten';

  @override
  String get householdEmptyTitle => 'Lege die Personen an, die mitessen';

  @override
  String get householdEmptyMessage =>
      'Mit Personen kannst du Mahlzeiten zuordnen, auch verschiedene Rezepte für verschiedene Leute am selben Tisch.';

  @override
  String get householdPersonName => 'Name';

  @override
  String get householdPersonNameRequired => 'Bitte gib einen Namen ein.';

  @override
  String get householdPhotoTitle => 'Foto';

  @override
  String get householdPhotoCamera => 'Kamera';

  @override
  String get householdPhotoGallery => 'Galerie';

  @override
  String get householdPhotoRemove => 'Foto entfernen';

  @override
  String get householdDietsTitle => 'Ernährungsform';

  @override
  String get householdDietsHelp => 'Mehrfachauswahl möglich.';

  @override
  String get householdRestrictionsTitle => 'Einschränkungen';

  @override
  String get householdRestrictionsHelp =>
      'Zum Beispiel Allergien oder Zutaten, die jemand nicht isst.';

  @override
  String get householdRestrictionsHint => 'z. B. Erdnüsse';

  @override
  String get householdRestrictionAdd => 'Einschränkung hinzufügen';

  @override
  String get householdTagsTitle => 'Tags';

  @override
  String get householdTagsHint => 'z. B. Eltern';

  @override
  String get householdTagAdd => 'Tag hinzufügen';

  @override
  String householdChipRemove(String label) {
    return '„$label“ entfernen';
  }

  @override
  String get householdActiveTitle => 'Aktiv';

  @override
  String get householdActiveHelp =>
      'Aktive Personen werden bei neuen Mahlzeiten automatisch vorausgewählt.';

  @override
  String get householdStatusActive => 'Aktiv';

  @override
  String get householdStatusInactive => 'Inaktiv';

  @override
  String householdActiveSwitchLabel(String name) {
    return '$name aktiv';
  }

  @override
  String householdPersonSemantics(String name, String status) {
    return '$name, $status';
  }

  @override
  String get householdPersonEditHint => 'Tippen, um die Person zu bearbeiten';

  @override
  String get householdNoDetails => 'Keine Angaben';

  @override
  String get householdDeletePerson => 'Person löschen';

  @override
  String householdDeleteTitle(String name) {
    return '$name löschen?';
  }

  @override
  String householdDeleteMessage(String name) {
    return '$name wird auch aus allen geplanten Mahlzeiten entfernt. Die Mahlzeiten und Rezepte selbst bleiben erhalten.';
  }

  @override
  String householdDeletedSnack(String name) {
    return '$name wurde gelöscht.';
  }

  @override
  String get householdSaveFailed =>
      'Die Person konnte nicht gespeichert werden.';

  @override
  String get importTitle => 'Rezept hinzufügen';

  @override
  String get importHubIntro =>
      'Wie möchtest du dein Rezept erfassen? Egal welchen Weg du wählst: Du prüfst und bearbeitest das Ergebnis, bevor etwas gespeichert wird.';

  @override
  String get importTextTitle => 'Text einfügen';

  @override
  String get importTextSubtitle =>
      'Rezepttext eintippen oder aus der Zwischenablage einfügen.';

  @override
  String get importPdfTitle => 'PDF-Datei';

  @override
  String get importPdfSubtitle => 'Rezept aus einer PDF-Datei mit Text lesen.';

  @override
  String get importWebTitle => 'Weblink';

  @override
  String get importWebSubtitle =>
      'Rezeptseite aus dem Internet laden. Dieser Weg braucht eine Verbindung.';

  @override
  String get importPhotoTitle => 'Foto';

  @override
  String get importPhotoSubtitle =>
      'Rezept abfotografieren oder ein Bild aus der Galerie wählen.';

  @override
  String get importPhotoUnavailableShort =>
      'Nicht verfügbar: Auf diesem Gerät steht keine Texterkennung bereit. Nutze Text, PDF oder die manuelle Eingabe.';

  @override
  String get importManualTitle => 'Lieber selbst eintippen?';

  @override
  String get importManualMessage =>
      'Du kannst jedes Rezept auch manuell erfassen.';

  @override
  String get importManualButton => 'Rezept manuell erfassen';

  @override
  String get importAsText => 'Als Text einfügen';

  @override
  String get importCancelled => 'Import abgebrochen.';

  @override
  String get importProgressNote =>
      'Das kann einen Moment dauern. Du kannst jederzeit abbrechen.';

  @override
  String get importProgressText => 'Text wird gelesen …';

  @override
  String get importProgressPdf => 'PDF wird gelesen …';

  @override
  String get importProgressWeb => 'Webseite wird geladen …';

  @override
  String get importProgressPhoto => 'Text im Foto wird erkannt …';

  @override
  String get importNothingFound =>
      'Es wurde kein Rezept erkannt. Prüfe die Quelle oder erfasse das Rezept manuell.';

  @override
  String get importTextScreenTitle => 'Text einfügen';

  @override
  String get importTextIntro =>
      'Füge den Text eines Rezepts ein, zum Beispiel aus einer Nachricht, einer Notiz oder von einer Webseite. Name, Zutaten, Mengen, Schritte und Zeiten werden automatisch erkannt. Du prüfst alles, bevor es gespeichert wird.';

  @override
  String get importTextFieldLabel => 'Rezepttext';

  @override
  String get importTextFieldHint => 'Rezept hier einfügen oder eintippen …';

  @override
  String get importPasteClipboard => 'Aus Zwischenablage einfügen';

  @override
  String get importClipboardEmpty => 'Die Zwischenablage enthält keinen Text.';

  @override
  String get importTextAnalyze => 'Rezept erkennen';

  @override
  String importSourceLine(String source) {
    return 'Quelle: $source';
  }

  @override
  String get importFormatTitle => 'So erkennt die App dein Rezept';

  @override
  String get importFormatBody =>
      'Die erste Zeile ist der Rezeptname. Zutaten stehen zeilenweise unter „Zutaten“, die Schritte unter „Zubereitung“. Auch kopierter Webseiten-Text mit HTML wird erkannt.';

  @override
  String get importFormatExample =>
      'Spaghetti Carbonara\nPortionen: 2\n\nZutaten\n200 g Spaghetti\n100 g Speck\n2 Eier\n\nZubereitung\n1. Spaghetti 10 Minuten kochen.\n2. Speck anbraten.\n3. Alles mit den Eiern vermengen.';

  @override
  String get importFormatUseExample => 'Beispiel einsetzen';

  @override
  String get importPdfScreenTitle => 'PDF importieren';

  @override
  String get importPdfIntro =>
      'Wähle eine PDF-Datei mit einem Rezept. Der Text im PDF wird direkt auf deinem Gerät gelesen. Du prüfst das Ergebnis, bevor es gespeichert wird.';

  @override
  String get importPdfPick => 'PDF-Datei wählen';

  @override
  String get importPdfScanHint =>
      'Gescannte PDFs bestehen oft nur aus Bildern und enthalten keinen Text. Dafür eignet sich der Foto-Import.';

  @override
  String get importPdfToPhoto => 'Stattdessen Foto-Import';

  @override
  String get importWebScreenTitle => 'Weblink importieren';

  @override
  String get importWebIntro =>
      'Gib die Adresse einer Rezeptseite ein. Die Seite wird nur auf deinen Wunsch aus dem Internet geladen. Du prüfst das Ergebnis, bevor es gespeichert wird.';

  @override
  String get importWebFieldLabel => 'Webadresse';

  @override
  String get importWebFieldHint => 'https://www.beispiel.de/rezept';

  @override
  String get importWebLoad => 'Rezept laden';

  @override
  String get importWebOfflineNote =>
      'Dieser Weg braucht Internet. Es wird nur die Anfrage an die Webseite gesendet, es gibt keinen eigenen Server. Ohne Verbindung kopierst du den Text der Seite und fügst ihn als Text ein.';

  @override
  String get importConsentTitle => 'Webseite aus dem Internet laden?';

  @override
  String importConsentMessage(String host) {
    return 'Die Seite $host wird aus dem Internet geladen. Dabei wird nur die Anfrage an die Webseite gesendet. Aus der App werden keine Daten übertragen.';
  }

  @override
  String get importConsentRemember => 'Nicht mehr fragen';

  @override
  String get importConsentConfirm => 'Seite laden';

  @override
  String get importPhotoScreenTitle => 'Foto importieren';

  @override
  String get importPhotoIntro =>
      'Fotografiere ein Rezept aus einem Kochbuch oder einer Zeitschrift, oder wähle ein Bild aus der Galerie. Du prüfst das erkannte Rezept, bevor es gespeichert wird.';

  @override
  String get importPhotoPrivacy =>
      'Die Texterkennung läuft vollständig auf deinem Gerät. Das Foto wird nirgendwohin gesendet und nicht als Rezeptbild gespeichert.';

  @override
  String get importPhotoCamera => 'Foto aufnehmen';

  @override
  String get importPhotoGallery => 'Aus Galerie wählen';

  @override
  String get importPhotoTipsTitle => 'Tipps für ein gutes Ergebnis';

  @override
  String get importPhotoTip1 =>
      'Gute Beleuchtung ohne Schatten und Spiegelungen.';

  @override
  String get importPhotoTip2 => 'Die Seite gerade und flach halten.';

  @override
  String get importPhotoTip3 =>
      'Nah genug herangehen, sodass der Text das Bild füllt.';

  @override
  String get importPhotoTip4 => 'Ein Rezept pro Foto.';

  @override
  String get importPhotoErrorTip =>
      'Tipp: Mache ein schärferes Foto bei guter Beleuchtung und halte die Seite gerade.';

  @override
  String get importPhotoUnavailableBody =>
      'Auf diesem Gerät steht keine Texterkennung bereit. Du kannst das Rezept stattdessen als Text einfügen oder manuell erfassen.';

  @override
  String get importFileTitle => 'Rezeptdatei';

  @override
  String get importFileSubtitle =>
      'Rezepte oder eine geteilte Woche aus einer neXart-cook-Datei übernehmen.';

  @override
  String get incomingFailed => 'Die Datei ließ sich nicht öffnen.';

  @override
  String get incomingIsBackup =>
      'Das ist eine Sicherung. Stelle sie unter „Mehr“ › „Backup und Wiederherstellung“ wieder her.';

  @override
  String get onlineSearchTitle => 'Produkt online suchen';

  @override
  String get onlineSearchLabel => 'Produktname';

  @override
  String get onlineSearchHint => 'z. B. La Mia Familia Vier Käse';

  @override
  String get onlineSearchRun => 'Suchen';

  @override
  String get onlineSearchPrivacy =>
      'Gesucht wird bei Open Food Facts, einer offenen Datenbank, ohne Anmeldung. Gesendet werden nur deine Suchwörter.';

  @override
  String get onlineSearching => 'Produkte werden gesucht …';

  @override
  String get onlineSearchNothing =>
      'Nichts gefunden. Versuche andere oder weniger Wörter, oder lies den Strichcode der Packung ein.';

  @override
  String get onlineSearchAttribution =>
      'Daten: Open Food Facts (offene Datenbank, ODbL). Produktfotos: CC BY-SA.';

  @override
  String onlinePackCount(int count) {
    return '$count Stück je Packung';
  }

  @override
  String get onlineLoadingDetails => 'Details werden geladen …';

  @override
  String get onlineConsentTitle => 'Online suchen?';

  @override
  String get onlineConsentMessage =>
      'Deine Suchwörter werden an Open Food Facts bzw. Wikimedia Commons gesendet, beide offen und ohne Anmeldung. Fotos werden von dort geladen. Sonst wird nichts übertragen.';

  @override
  String get onlineConsentConfirm => 'Suchen';

  @override
  String get onlineHubTitle => 'Produkt online suchen';

  @override
  String get onlineHubSubtitle =>
      'Nach dem Namen suchen, mit Foto und Packungsinhalt aus einer offenen Datenbank.';

  @override
  String get onlineProductCardTitle => 'Nach Namen suchen';

  @override
  String get onlineProductCardText =>
      'Findet Name, Foto und Packungsinhalt bei Open Food Facts, ohne Anmeldung.';

  @override
  String get onlineProductCardButton => 'Online suchen';

  @override
  String get onlineProductPhotoLoading => 'Produktfoto wird geladen …';

  @override
  String get onlineProductPhotoFailed =>
      'Das Produktfoto konnte nicht geladen werden. Das Rezept entsteht ohne Foto.';

  @override
  String get onlinePhotoTitle => 'Foto online suchen';

  @override
  String get onlinePhotoLabel => 'Wonach suchen?';

  @override
  String get onlinePhotoHint => 'z. B. Pizza Vier Käse';

  @override
  String get onlinePhotoPrivacy =>
      'Gesucht wird bei Open Food Facts (Produktfotos) und Wikimedia Commons (freie Fotos), ohne Anmeldung. Gesendet werden nur deine Suchwörter.';

  @override
  String get onlinePhotoSearching => 'Fotos werden gesucht …';

  @override
  String get onlinePhotoSectionProducts => 'Produktfotos · Open Food Facts';

  @override
  String get onlinePhotoSectionCommons => 'Freie Fotos · Wikimedia Commons';

  @override
  String get onlinePhotoNone => 'Keine Fotos gefunden.';

  @override
  String onlinePhotoOpen(String title) {
    return 'Foto ansehen: $title';
  }

  @override
  String get onlinePhotoUse => 'Foto übernehmen';

  @override
  String get onlinePhotoDownloading => 'Foto wird geladen …';

  @override
  String onlinePhotoCredit(String credit) {
    return 'Foto: $credit';
  }

  @override
  String get onlineEditorPhotoButton => 'Online suchen';

  @override
  String get onlineAddIngredient => 'Online suchen';

  @override
  String onlineIngredientAdded(String name) {
    return '$name wurde als Zutat hinzugefügt.';
  }

  @override
  String get onlineItemSearch => 'Produkt online suchen';

  @override
  String get onlineErrorPhotoOffline =>
      'Das Foto konnte nicht geladen werden. Prüfe dein Netz.';

  @override
  String get onlineErrorPhoto => 'Das Foto konnte nicht geladen werden.';

  @override
  String get onlineErrorCommonsOffline =>
      'Keine Verbindung zu Wikimedia Commons. Prüfe dein Netz.';

  @override
  String get onlineErrorCommonsTimeout =>
      'Wikimedia Commons hat nicht rechtzeitig geantwortet. Versuche es noch einmal.';

  @override
  String get onlineErrorCommonsSecure =>
      'Die sichere Verbindung zu Wikimedia Commons ist fehlgeschlagen. Prüfe Datum und Uhrzeit deines Geräts und das Netzwerk.';

  @override
  String get onlineErrorCommonsBusy =>
      'Wikimedia Commons ist gerade überlastet. Versuche es in einer Minute noch einmal.';

  @override
  String get onlineErrorCommons =>
      'Wikimedia Commons hat unerwartet geantwortet. Versuche es später noch einmal.';

  @override
  String planWeekLabel(int week, String range) {
    return 'KW $week · $range';
  }

  @override
  String planWeekRangeSameMonth(String start, String end) {
    return '$start–$end';
  }

  @override
  String planWeekRangeSameYear(String start, String end) {
    return '$start–$end';
  }

  @override
  String planWeekRangeCrossYear(String start, String end) {
    return '$start–$end';
  }

  @override
  String get planPatternRangeSameMonthStart => 'd.';

  @override
  String get planPatternRangeSameMonthEnd => 'd. MMM y';

  @override
  String get planPatternRangeSameYearStart => 'd. MMM';

  @override
  String get planPatternRangeSameYearEnd => 'd. MMM y';

  @override
  String get planPatternRangeCrossYearStart => 'd. MMM y';

  @override
  String get planPatternRangeCrossYearEnd => 'd. MMM y';

  @override
  String get planPatternDayLong => 'EEEE d. MMMM';

  @override
  String get planPatternDayShort => 'd. MMM';

  @override
  String get planPatternDayChip => 'EEE d';

  @override
  String get planRelativeThisWeek => 'Aktuelle Woche';

  @override
  String get planRelativeNextWeek => 'Nächste Woche';

  @override
  String get planRelativePreviousWeek => 'Vorherige Woche';

  @override
  String planRelativeInWeeks(int count) {
    return 'In $count Wochen';
  }

  @override
  String planRelativeWeeksAgo(int count) {
    return 'Vor $count Wochen';
  }

  @override
  String get planPreviousWeekTooltip => 'Vorherige Woche';

  @override
  String get planNextWeekTooltip => 'Nächste Woche';

  @override
  String get planPickWeekHint => 'Tippen, um eine andere Woche zu wählen';

  @override
  String get planGoToCurrentWeek => 'Zur aktuellen Woche';

  @override
  String planNotCurrentHint(String relative) {
    return 'Du siehst nicht die aktuelle Woche ($relative).';
  }

  @override
  String planSummary(int planned, int total) {
    return '$planned von $total Mahlzeiten geplant';
  }

  @override
  String get planEmptyPlanTitle => 'Dein Wochenplan ist noch leer';

  @override
  String get planEmptyPlanMessage =>
      'Tippe bei einem Tag auf „hinzufügen“ und wähle ein Rezept. Du musst nicht jede Mahlzeit planen, auch eine unvollständige Woche ist völlig in Ordnung.';

  @override
  String get planEmptyWeekTitle => 'In dieser Woche ist noch nichts geplant';

  @override
  String get planEmptyWeekMessage =>
      'Tippe bei einem Tag auf „hinzufügen“. Über das Menü oben kannst du auch eine fertig geplante Woche in die nächste kopieren.';

  @override
  String get planSlotAdd => 'hinzufügen';

  @override
  String planSlotEmptySemantics(String day, String slot) {
    return '$day, $slot: noch nichts geplant';
  }

  @override
  String get planSlotEmptyHint => 'Tippen, um ein Rezept hinzuzufügen';

  @override
  String planSlotAddAnotherTooltip(String slot) {
    return 'Weiteres Rezept für $slot hinzufügen';
  }

  @override
  String planEntrySemantics(
    String day,
    String slot,
    String recipe,
    String quantity,
  ) {
    return '$day, $slot: $recipe, $quantity';
  }

  @override
  String planEntryForPersons(String names) {
    return 'für $names';
  }

  @override
  String planNamesJoin(String others, String last) {
    return '$others und $last';
  }

  @override
  String get planEntryEditHint => 'Tippen, um die Mahlzeit zu bearbeiten';

  @override
  String get planHintFromStock => 'aus Vorrat';

  @override
  String get planHintBuy => 'neu einkaufen';

  @override
  String get planHintPartial => 'teils aus Vorrat';

  @override
  String get planRecipeMissing => 'Rezept nicht mehr vorhanden';

  @override
  String get planDropHere => 'Hier ablegen';

  @override
  String get planActionMove => 'Verschieben';

  @override
  String get planEntryRemoveTooltip => 'Rezept aus der Mahlzeit entfernen';

  @override
  String planEntryRemovedSnack(String recipe) {
    return '„$recipe“ entfernt.';
  }

  @override
  String planEntryAddedSnack(String recipe, String day, String slot) {
    return '„$recipe“ geplant: $day, $slot.';
  }

  @override
  String planEntryMovedSnack(String day, String slot) {
    return 'Verschoben nach $day, $slot.';
  }

  @override
  String get planMenuCopyWeek => 'Woche in nächste Woche kopieren';

  @override
  String get planCopyNothing =>
      'In dieser Woche ist nichts geplant, das sich kopieren ließe.';

  @override
  String get planCopyConfirmTitle => 'Woche kopieren?';

  @override
  String planCopyConfirmMessage(int count, String range, String nextRange) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
    );
    return '$_temp0 aus $range werden in die nächste Woche ($nextRange) kopiert. Was dort schon geplant ist, bleibt erhalten; die kopierten Rezepte kommen dazu.';
  }

  @override
  String planCopiedSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
    );
    return '$_temp0 in die nächste Woche kopiert.';
  }

  @override
  String get planCopiedShow => 'Ansehen';

  @override
  String planEditorTitle(String slot, String day) {
    return '$slot · $day';
  }

  @override
  String get planEditorEmpty => 'In dieser Mahlzeit ist nichts mehr geplant.';

  @override
  String get planEditorAddRecipe => 'Weiteres Rezept hinzufügen';

  @override
  String planEditorPickRecipeTitle(String slot) {
    return 'Rezept für $slot wählen';
  }

  @override
  String get planEditorClear => 'Ganze Mahlzeit leeren';

  @override
  String get planClearTitle => 'Mahlzeit leeren?';

  @override
  String planClearMessage(int count, String slot, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Rezepte werden',
      one: 'Das Rezept wird',
    );
    return '$_temp0 aus $slot am $day entfernt.';
  }

  @override
  String get planClearedSnack => 'Mahlzeit geleert.';

  @override
  String get planQuantityLabel => 'Menge';

  @override
  String get planQuantityInvalid => 'Bitte gib eine Menge größer als 0 ein.';

  @override
  String get planQuantityDecrease => 'Menge verringern';

  @override
  String get planQuantityIncrease => 'Menge erhöhen';

  @override
  String get planPersonsLabel => 'Personen';

  @override
  String get planPersonsHelp => 'Wer isst dieses Rezept mit?';

  @override
  String get planPersonsNoneInHousehold =>
      'Im Haushalt sind noch keine Personen angelegt. Du findest sie unter „Haushalt“.';

  @override
  String planPersonInactive(String name) {
    return '$name (inaktiv)';
  }

  @override
  String get planMoveTitle => 'Verschieben nach';

  @override
  String get planMoveConfirm => 'Verschieben';

  @override
  String get planDayLabel => 'Tag';

  @override
  String get planSlotLabel => 'Mahlzeit';

  @override
  String get planOtherDate => 'Anderes Datum …';

  @override
  String get planDatePickerHelp => 'Datum wählen';

  @override
  String get planAddTitle => 'Zum Wochenplan hinzufügen';

  @override
  String planAddExisting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'In dieser Mahlzeit sind schon $count Rezepte geplant. Das neue kommt dazu.',
      one:
          'In dieser Mahlzeit ist schon 1 Rezept geplant. Das neue kommt dazu.',
    );
    return '$_temp0';
  }

  @override
  String get planAddConfirm => 'Zum Plan hinzufügen';

  @override
  String get planWeekPickerTitle => 'Woche wählen';

  @override
  String get planWeekPickerCalendar => 'Datum im Kalender wählen';

  @override
  String planWeekPickerSummary(int planned, int total) {
    return '$planned von $total geplant';
  }

  @override
  String get planQuantitySheetTitle => 'Wie viel einplanen?';

  @override
  String planQuantityBatch(String quantity) {
    return 'Ein Ansatz ergibt $quantity.';
  }

  @override
  String planChoiceHousehold(String quantity) {
    return '$quantity · Haushalt';
  }

  @override
  String planChoiceBatch(String quantity) {
    return '$quantity · 1 Ansatz';
  }

  @override
  String planChoiceBatches(String quantity, int count) {
    return '$quantity · $count Ansätze';
  }

  @override
  String get planQuantityConfirm => 'Einplanen';

  @override
  String planPickerSuggestion(String quantity) {
    return 'Vorschlag: $quantity';
  }

  @override
  String get planSuggestButton => 'Woche vorschlagen';

  @override
  String get planSuggestTitle => 'Wochenvorschlag';

  @override
  String get planSuggestIntro =>
      'Vorschläge für die freien Mahlzeiten, passend zu Personen, Vorrat und Abwechslung. Geplant wird erst, wenn du übernimmst.';

  @override
  String get planSuggestMeals => 'Mahlzeiten';

  @override
  String get planSuggestPersons => 'Wer isst mit?';

  @override
  String get planSuggestPastWeek =>
      'Diese Woche ist vorbei. Wechsle im Plan zu einer aktuellen Woche.';

  @override
  String get planSuggestNoFreeSlot =>
      'Für die gewählten Mahlzeiten ist in dieser Woche nichts mehr frei.';

  @override
  String get planSuggestNoRecipe =>
      'Kein passendes Rezept gefunden. Prüfe Mahlzeiten, Personen und Ernährungsformen.';

  @override
  String get planSuggestNoSlotChosen => 'Wähle mindestens eine Mahlzeit.';

  @override
  String get planSuggestBreakfastHint =>
      'Frühstück schlägt die App nur aus Rezepten mit dem Tag „frühstück“ vor.';

  @override
  String get planSuggestOther => 'Anderes Gericht';

  @override
  String get planSuggestRemove => 'Weglassen';

  @override
  String get planSuggestShuffle => 'Neu mischen';

  @override
  String planSuggestApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten übernehmen',
      one: '1 Mahlzeit übernehmen',
      zero: 'Übernehmen',
    );
    return '$_temp0';
  }

  @override
  String get planSuggestNoOther => 'Es gibt kein anderes passendes Rezept.';

  @override
  String planSuggestDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten geplant.',
      one: '1 Mahlzeit geplant.',
    );
    return '$_temp0';
  }

  @override
  String planSuggestChangeQuantity(String quantity) {
    return 'Menge ändern: $quantity';
  }

  @override
  String get planReasonPantryFull => 'alles da';

  @override
  String get planReasonPantryPartial => 'teilweise da';

  @override
  String get planReasonFavorite => 'Favorit';

  @override
  String get planReasonQuick => 'schnell';

  @override
  String get planReasonLongAgo => 'lange nicht';

  @override
  String planReasonLeftovers(String names) {
    return 'verbraucht $names';
  }

  @override
  String planSuggestLeftovers(String names) {
    return 'Bald fällig: $names. Passende Gerichte haben Vorrang.';
  }

  @override
  String get planMenuShareWeek => 'Woche teilen';

  @override
  String get planMenuImportWeek => 'Geteilte Woche übernehmen';

  @override
  String get weekShareNothing => 'In dieser Woche ist nichts geplant.';

  @override
  String weekShareSubject(String week) {
    return 'Wochenplan $week';
  }

  @override
  String get weekImportTitle => 'Geteilte Woche';

  @override
  String weekImportFrom(String week) {
    return 'Geteilt: $week';
  }

  @override
  String get weekImportTarget => 'In welche Woche?';

  @override
  String get weekImportReplace => 'Belegte Mahlzeiten ersetzen';

  @override
  String get weekImportReplaceHint =>
      'Sonst kommen die geteilten Gerichte dazu.';

  @override
  String get weekImportNew => 'neues Rezept';

  @override
  String weekImportAlready(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten sind schon genauso geplant.',
      one: '1 Mahlzeit ist schon genauso geplant.',
    );
    return '$_temp0';
  }

  @override
  String weekImportUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten lassen sich nicht lesen.',
      one: '1 Mahlzeit lässt sich nicht lesen.',
    );
    return '$_temp0';
  }

  @override
  String get weekImportEmpty => 'Hier gibt es nichts Neues zu übernehmen.';

  @override
  String weekImportApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten übernehmen',
      one: '1 Mahlzeit übernehmen',
      zero: 'Nichts zu übernehmen',
    );
    return '$_temp0';
  }

  @override
  String weekImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mahlzeiten übernommen.',
      one: '1 Mahlzeit übernommen.',
    );
    return '$_temp0';
  }

  @override
  String get productHubTitle => 'Produkt';

  @override
  String get productHubSubtitle =>
      'Strichcode, Vorder- und Rückseite einer Verpackung fotografieren. Daraus entsteht ein Rezept mit der Zubereitung von der Packung.';

  @override
  String get productScreenTitle => 'Produkt importieren';

  @override
  String get productIntro =>
      'Fotografiere den Strichcode einer Verpackung und dazu Vorder- und Rückseite. Daraus entsteht ein Rezept: die Packung als Zutat, dazu die Zutaten, die du laut Packung brauchst, und die Zubereitung mit Timer. Du prüfst alles, bevor es gespeichert wird.';

  @override
  String get productSectionBarcode => 'Strichcode';

  @override
  String get productSectionPhotos => 'Fotos der Packung';

  @override
  String get productSectionRecipe => 'Rezept';

  @override
  String get productNumberLabel => 'Nummer unter dem Strichcode';

  @override
  String get productNumberHint => 'z. B. 4006381333931';

  @override
  String get productLookup => 'Nachschlagen';

  @override
  String get productLookupPrivacy =>
      'Beim Nachschlagen geht nur die Nummer an Open Food Facts, eine offene Datenbank für Lebensmittel. Gibt es dort ein Produktfoto, lädt die App es. Deine Fotos und Texte bleiben auf deinem Gerät.';

  @override
  String get productFoundSource =>
      'Quelle: Open Food Facts (offene Datenbank, ODbL)';

  @override
  String get productNotFound =>
      'Bei Open Food Facts gibt es zu dieser Nummer kein Produkt. Fotografiere Vorder- und Rückseite oder gib den Namen selbst ein.';

  @override
  String get productPhotoFront => 'Vorderseite';

  @override
  String get productPhotoBack => 'Rückseite';

  @override
  String get productPhotoFrontHint => 'für den Namen des Produkts';

  @override
  String get productPhotoBackHint => 'für Zubereitung und Zutaten';

  @override
  String get productPhotoNone => 'Noch kein Foto';

  @override
  String productPhotoRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zeilen',
      one: '1 Zeile',
    );
    return 'Text erkannt ($_temp0)';
  }

  @override
  String get productPhotoOnlyCode => 'Nur der Strichcode wurde erkannt';

  @override
  String get productFrontCamera => 'Vorderseite fotografieren';

  @override
  String get productFrontGallery => 'Vorderseite aus der Galerie wählen';

  @override
  String get productFrontRemove => 'Erkannten Text der Vorderseite entfernen';

  @override
  String get productBackCamera => 'Rückseite fotografieren';

  @override
  String get productBackGallery => 'Rückseite aus der Galerie wählen';

  @override
  String get productBackRemove => 'Erkannten Text der Rückseite entfernen';

  @override
  String get productPhotosTip =>
      'Halte die Rückseite gerade und bei guter Beleuchtung: Dort steht die Zubereitung. Die Texterkennung läuft auf deinem Gerät, die Fotos werden nirgendwohin gesendet und nicht gespeichert.';

  @override
  String productBarcodeInPhoto(String code) {
    return 'Strichcode im Foto erkannt: $code';
  }

  @override
  String get productNameLabel => 'Name des Rezepts';

  @override
  String get productNameHint => 'z. B. Maggi Fix für Tomaten-Bolognese';

  @override
  String productStepsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schritte',
      one: '1 Schritt',
    );
    return 'Zubereitung: $_temp0 erkannt';
  }

  @override
  String get productStepsMissing =>
      'Keine Zubereitung erkannt. Fotografiere die Rückseite oder ergänze die Schritte im Editor.';

  @override
  String productNeedsFound(int count) {
    return 'Zutaten, die du dazu brauchst: $count erkannt';
  }

  @override
  String get productNeedsNone =>
      'Keine zusätzlichen Zutaten erkannt. Du kannst sie im Editor ergänzen.';

  @override
  String get productCreate => 'Rezept anlegen';

  @override
  String get productToPantry => 'Packung in den Vorrat legen';

  @override
  String productPantrySaved(String name) {
    return '$name liegt jetzt im Vorrat.';
  }

  @override
  String get productNothingYet =>
      'Scanne einen Strichcode, fotografiere die Packung oder gib einen Namen ein.';

  @override
  String get productProgressLookup => 'Produkt wird nachgeschlagen …';

  @override
  String get productProgressPhoto => 'Foto wird gelesen …';

  @override
  String get productDraftMissingStep =>
      'Zubereitung laut Packung. Schritte hier ergänzen.';

  @override
  String productDraftServings(int count) {
    return 'Laut Packung für $count Portionen.';
  }

  @override
  String productDraftIngredients(String text) {
    return 'Zutaten des Produkts: $text';
  }

  @override
  String productDraftSourceOff(String code) {
    return 'Open Food Facts, Strichcode $code';
  }

  @override
  String get productDraftSourcePhoto => 'Produktverpackung (Fotos)';

  @override
  String get productConsentTitle => 'Produkt bei Open Food Facts nachschlagen?';

  @override
  String productConsentMessage(String code) {
    return 'Die Nummer $code wird an Open Food Facts (openfoodfacts.org) gesendet, eine offene Datenbank für Lebensmittel. Gibt es dort ein Produktfoto, lädt die App es. Deine Fotos und Texte werden nicht übertragen.';
  }

  @override
  String get productConsentRemember => 'Nicht mehr fragen';

  @override
  String get productConsentConfirm => 'Nachschlagen';

  @override
  String get productErrorInvalidBarcode =>
      'Die Nummer ist nicht gültig. Prüfe die Ziffern unter dem Strichcode (8 oder 13 Stellen).';

  @override
  String get productErrorOffline =>
      'Keine Verbindung zu Open Food Facts. Prüfe dein Netz oder fotografiere stattdessen Vorder- und Rückseite.';

  @override
  String get productErrorTimeout =>
      'Open Food Facts hat nicht rechtzeitig geantwortet. Versuche es noch einmal.';

  @override
  String get productErrorSecure =>
      'Die sichere Verbindung zu Open Food Facts ist fehlgeschlagen. Prüfe Datum und Uhrzeit deines Geräts und das Netzwerk.';

  @override
  String get productErrorRateLimited =>
      'Open Food Facts ist gerade überlastet. Versuche es in einer Minute noch einmal.';

  @override
  String get productErrorServer =>
      'Open Food Facts meldet einen Fehler. Versuche es später noch einmal.';

  @override
  String get productErrorUnexpected =>
      'Open Food Facts hat unerwartet geantwortet. Versuche es später noch einmal.';

  @override
  String get productBarcodeCamera => 'Strichcode fotografieren';

  @override
  String get productBarcodeGallery =>
      'Foto des Strichcodes aus der Galerie wählen';

  @override
  String get productBarcodeTip =>
      'Halte die Kamera etwa 15 cm vor den Strichcode: scharf, gut beleuchtet und möglichst groß im Bild. Die Kamera bedient die Kamera-App deines Telefons, das Foto bleibt auf dem Gerät. Klappt es nicht, tippe die Nummer unter dem Strichcode ein.';

  @override
  String get productProgressBarcode => 'Strichcode wird gelesen …';

  @override
  String get productErrorNoBarcode =>
      'Im Foto wurde kein Strichcode erkannt. Versuche es noch einmal aus etwa 15 cm, scharf und gut beleuchtet, oder tippe die Nummer unter dem Strichcode ein.';

  @override
  String get recipesTitle => 'Rezepte';

  @override
  String get recipesSearchHint => 'Rezepte, Zutaten oder Tags suchen';

  @override
  String get recipesSearchClear => 'Suche leeren';

  @override
  String get recipesFilterButton => 'Filter und Sortierung';

  @override
  String get recipesFilterTitle => 'Filter und Sortierung';

  @override
  String get recipesFilterSort => 'Sortierung';

  @override
  String get recipesSortName => 'Name (A–Z)';

  @override
  String get recipesSortRecentlyUpdated => 'Zuletzt geändert';

  @override
  String get recipesSortRecentlyCooked => 'Zuletzt gekocht';

  @override
  String get recipesFilterFavorites => 'Nur Favoriten';

  @override
  String get recipesFilterDuration => 'Maximale Dauer';

  @override
  String get recipesFilterAnyDuration => 'Beliebig';

  @override
  String recipesFilterDurationUpTo(int minutes) {
    return 'bis $minutes Min.';
  }

  @override
  String get recipesFilterDiets => 'Ernährungsform';

  @override
  String get recipesFilterPersons => 'Passend für';

  @override
  String get recipesFilterPersonsHint =>
      'Zeigt nur Rezepte, die zu allen gewählten Personen passen (Ernährungsformen und Einschränkungen).';

  @override
  String get recipesFilterNoPersons =>
      'Es gibt keine aktiven Personen im Haushalt.';

  @override
  String get recipesFilterTags => 'Tags';

  @override
  String get recipesFilterNoTags => 'Noch keine Tags vorhanden.';

  @override
  String recipesFilterAllTags(int count) {
    return 'Alle $count Tags anzeigen';
  }

  @override
  String get recipesFilterFewerTags => 'Weniger Tags anzeigen';

  @override
  String recipesFilterShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte anzeigen',
      one: '1 Rezept anzeigen',
      zero: 'Keine Rezepte anzeigen',
    );
    return '$_temp0';
  }

  @override
  String recipesFilterRemove(String label) {
    return 'Filter entfernen: $label';
  }

  @override
  String get recipesFilterReset => 'Filter zurücksetzen';

  @override
  String recipesFilterActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Filter aktiv',
      one: '1 Filter aktiv',
      zero: 'Keine Filter aktiv',
    );
    return '$_temp0';
  }

  @override
  String recipesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte',
      one: '1 Rezept',
    );
    return '$_temp0';
  }

  @override
  String recipesCountFiltered(int shown, int total) {
    return '$shown von $total Rezepten';
  }

  @override
  String recipesYield(String quantity) {
    return 'Menge: $quantity';
  }

  @override
  String recipesCardDuration(String duration) {
    return 'Dauer $duration';
  }

  @override
  String get recipesFavoriteAdd => 'Als Favorit markieren';

  @override
  String get recipesFavoriteRemove => 'Favorit entfernen';

  @override
  String get recipesFavoriteLabel => 'Favorit';

  @override
  String get recipesConsumptionHint =>
      'Nicht alle Zutaten werden in den Schritten vollständig verbraucht.';

  @override
  String get recipesEmptyTitle => 'Noch keine Rezepte';

  @override
  String get recipesEmptyMessage =>
      'Lege dein erstes Rezept an oder importiere eines aus Text, PDF, Webseite oder Foto.';

  @override
  String get recipesNoResultsTitle => 'Keine passenden Rezepte';

  @override
  String get recipesNoResultsMessage =>
      'Probiere eine andere Suche oder entferne einige Filter.';

  @override
  String get recipesAddTitle => 'Rezept hinzufügen';

  @override
  String get recipesNewRecipe => 'Neues Rezept';

  @override
  String get recipesNewRecipeSubtitle => 'Selbst eingeben';

  @override
  String get recipesImportRecipe => 'Rezept importieren';

  @override
  String get recipesImportRecipeSubtitle =>
      'Aus Text, PDF, Weblink, Foto oder Produkt';

  @override
  String get recipesImportFile => 'Rezeptdatei importieren';

  @override
  String get recipesImportFileSubtitle =>
      'Datei mit exportierten neXart-cook-Rezepten (.json, .gz)';

  @override
  String get recipesSelectMode => 'Mehrere auswählen';

  @override
  String get recipesSelectionCancel => 'Auswahl beenden';

  @override
  String recipesSelectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String get recipesSelectAll => 'Alle auswählen';

  @override
  String get recipesSelectNone => 'Auswahl aufheben';

  @override
  String get recipesExportSelected => 'Auswahl exportieren';

  @override
  String recipesExportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte exportieren',
      one: 'Rezept exportieren',
    );
    return '$_temp0';
  }

  @override
  String get recipesExportIntro =>
      'Du erhältst eine Datei, die du teilen oder in neXart cook wieder importieren kannst.';

  @override
  String get recipesExportMinimal => 'Minimal';

  @override
  String get recipesExportMinimalDesc =>
      'Name, Zutaten, Mengen, Schritte, Tags und Dauer. Ohne Bilder, Notizen und Favoriten.';

  @override
  String get recipesExportComplete => 'Vollständig';

  @override
  String get recipesExportCompleteDesc =>
      'Zusätzlich Bilder, Notizen, Favoriten und Zeitstempel.';

  @override
  String get recipesExportSubject => 'Rezepte aus neXart cook';

  @override
  String get recipesImportPreviewTitle => 'Rezeptdatei importieren';

  @override
  String recipesImportSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte können importiert werden.',
      one: '1 Rezept kann importiert werden.',
      zero: 'Aus dieser Datei kann kein Rezept importiert werden.',
    );
    return '$_temp0';
  }

  @override
  String get recipesImportNote =>
      'Die Rezepte werden als neue Rezepte angelegt. Vorhandene Rezepte bleiben unverändert.';

  @override
  String recipesImportSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte werden übersprungen',
      one: '1 Rezept wird übersprungen',
    );
    return '$_temp0';
  }

  @override
  String get recipesImportUnreadable =>
      'Die Angaben sind unvollständig oder beschädigt.';

  @override
  String recipesImportEntryNumber(int number) {
    return 'Eintrag $number';
  }

  @override
  String get recipesImportConsumptionNote =>
      'Nicht alle Zutaten werden in den Schritten verbraucht (nur ein Hinweis).';

  @override
  String recipesImportConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte importieren',
      one: '1 Rezept importieren',
    );
    return '$_temp0';
  }

  @override
  String recipesImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Rezepte importiert.',
      one: '1 Rezept importiert.',
    );
    return '$_temp0';
  }

  @override
  String get recipesImportEmptyFile => 'Die Datei enthält keine Rezepte.';

  @override
  String get recipesDetailTitle => 'Rezept';

  @override
  String get recipesNotFound => 'Dieses Rezept gibt es nicht mehr.';

  @override
  String get recipesMoreActions => 'Weitere Aktionen';

  @override
  String get recipesServingsTitle => 'Menge anpassen';

  @override
  String get recipesServingsDecrease => 'Menge verringern';

  @override
  String get recipesServingsIncrease => 'Menge erhöhen';

  @override
  String recipesServingsReset(String quantity) {
    return 'Original: $quantity';
  }

  @override
  String recipesServingsScaled(String quantity) {
    return 'Mengen umgerechnet auf $quantity.';
  }

  @override
  String get recipesScalingBatch => 'Ganze Ansätze';

  @override
  String get recipesScalingBatchHelp =>
      'Das Rezept liefert immer eine feste Menge, z. B. 1 Packung für 2 Pizzen. Beim Planen werden ganze Ansätze eingeplant, Reste bleiben als Bestand erhalten.';

  @override
  String get recipesScalingProportional => 'Anteilig';

  @override
  String get recipesScalingProportionalHelp =>
      'Zutaten werden anteilig berechnet: Für 3 von 4 Portionen werden 75 % der Zutaten gebraucht.';

  @override
  String get recipesIngredients => 'Zutaten';

  @override
  String get recipesIngredientsEmpty => 'Keine Zutaten angegeben.';

  @override
  String get recipesSteps => 'Zubereitung';

  @override
  String get recipesStepsEmpty => 'Keine Zubereitungsschritte angegeben.';

  @override
  String recipesStepNumber(int number) {
    return 'Schritt $number';
  }

  @override
  String get recipesStepUses => 'Zutaten:';

  @override
  String recipesStepTimer(String duration) {
    return 'Timer $duration';
  }

  @override
  String get recipesNotes => 'Notizen';

  @override
  String get recipesSource => 'Quelle';

  @override
  String recipesLastCooked(String date) {
    return 'Zuletzt gekocht: $date';
  }

  @override
  String get recipesConsumptionIncomplete =>
      'Nicht alle Zutaten werden in den Schritten vollständig verbraucht. Das kann zu Abweichungen bei Bestand und Einkaufsliste führen.';

  @override
  String recipesConsumptionAffected(String names) {
    return 'Betroffen: $names';
  }

  @override
  String get recipesConsumptionFix => 'Prüfen';

  @override
  String get recipesCook => 'Kochen';

  @override
  String get recipesAddToPlan => 'Zum Wochenplan';

  @override
  String get recipesDuplicate => 'Duplizieren';

  @override
  String recipesDuplicateName(String name) {
    return '$name (Kopie)';
  }

  @override
  String get recipesDuplicated => 'Rezept dupliziert.';

  @override
  String get recipesShare => 'Teilen und exportieren';

  @override
  String get recipesDeleteTitle => 'Rezept löschen?';

  @override
  String recipesDeleteMessage(String name) {
    return '„$name“ wird endgültig gelöscht. Geplante Mahlzeiten mit diesem Rezept werden aus dem Wochenplan entfernt.';
  }

  @override
  String get recipesDeleted => 'Rezept gelöscht.';

  @override
  String get recipesPickerTitle => 'Rezept auswählen';

  @override
  String get recipesPickerFitsPersons => 'Passt für ausgewählte Personen';

  @override
  String recipesPickerFitsPersonsNames(String names) {
    return 'Passt für: $names';
  }

  @override
  String get recipesPickerNoRecipes => 'Du hast noch keine Rezepte.';

  @override
  String get recipesMarkCooked => 'Als gekocht markieren';

  @override
  String recipesMarkedCooked(String name) {
    return '„$name“ als gekocht vermerkt.';
  }

  @override
  String get recipesPickerGroupReady => 'Mit deinem Vorrat machbar';

  @override
  String get recipesPickerGroupPartial => 'Teilweise machbar';

  @override
  String get recipesPickerGroupOther => 'Weitere Rezepte';

  @override
  String get recipesPickerAvailabilityHint =>
      'Nach Planung und Vorrat sortiert: oben stehen Gerichte, für die noch alles da ist.';

  @override
  String get recipesPickerAllAvailable => 'alles da';

  @override
  String recipesPickerPartial(int have, int total) {
    return '$have von $total Zutaten da';
  }

  @override
  String recipesPickerMissing(String names, int more) {
    String _temp0 = intl.Intl.pluralLogic(
      more,
      locale: localeName,
      other: ' und $more weitere',
      zero: '',
    );
    return 'Es fehlen: $names$_temp0';
  }

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsSectionLanguage => 'Sprache';

  @override
  String get settingsLanguageSystem => 'Systemsprache';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageHint =>
      'Die Sprache wird sofort umgestellt und gespeichert.';

  @override
  String get settingsSectionTheme => 'Design';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get settingsSectionCooking => 'Kochmodus';

  @override
  String get settingsVisualAlert => 'Visueller Timer-Alarm';

  @override
  String get settingsVisualAlertHint =>
      'Läuft ein Timer ab, wird der Alarm zusätzlich in Korall und Petrol angezeigt. Hilfreich bei Lärm oder wenn du schlecht hörst.';

  @override
  String get settingsReduceMotion => 'Bewegung reduzieren';

  @override
  String get settingsReduceMotionHint =>
      'Die App verzichtet auf unnötige Animationen. Der visuelle Timer-Alarm bleibt sichtbar, blinkt dann aber nicht. Die Systemeinstellung „Animationen entfernen“ wird zusätzlich beachtet.';

  @override
  String get settingsHaptics => 'Haptisches Feedback';

  @override
  String get settingsHapticsHint =>
      'Kurze Vibration beim Weiterschalten im Kochmodus und beim Timer-Alarm, wenn dein Gerät das unterstützt.';

  @override
  String get settingsKeepScreenOn => 'Bildschirm anlassen';

  @override
  String get settingsKeepScreenOnHint =>
      'Der Bildschirm bleibt im Kochmodus eingeschaltet, damit er beim Kochen nicht dunkel wird.';

  @override
  String get settingsSectionCategories => 'Warengruppen';

  @override
  String get settingsCategoriesHint =>
      'Einkaufsartikel werden nach Warengruppen sortiert. Die Standardgruppen sind fest, eigene Gruppen kannst du anlegen und wieder löschen.';

  @override
  String get settingsCategoriesSystem => 'Standardgruppen';

  @override
  String get settingsCategoriesCustom => 'Eigene Gruppen';

  @override
  String get settingsCategoriesNoCustom => 'Noch keine eigenen Gruppen.';

  @override
  String get settingsCategoryAdd => 'Eigene Gruppe hinzufügen';

  @override
  String get settingsCategoryAddTitle => 'Neue Warengruppe';

  @override
  String get settingsCategoryName => 'Name der Gruppe';

  @override
  String get settingsCategoryErrorEmpty => 'Bitte gib einen Namen ein.';

  @override
  String get settingsCategoryErrorDuplicate =>
      'Eine Gruppe mit diesem Namen gibt es schon.';

  @override
  String settingsCategoryDeleteTitle(String name) {
    return 'Gruppe „$name“ löschen?';
  }

  @override
  String get settingsCategoryDeleteMessage =>
      'Manuelle Einkaufsartikel in dieser Gruppe wandern nach „Sonstiges“. Rezepte bleiben unverändert.';

  @override
  String settingsCategoryAdded(String name) {
    return 'Gruppe „$name“ hinzugefügt.';
  }

  @override
  String settingsCategoryDeleted(String name) {
    return 'Gruppe „$name“ gelöscht.';
  }

  @override
  String settingsCategoryDeleteTooltip(String name) {
    return 'Gruppe „$name“ löschen';
  }

  @override
  String settingsCategorySystemSemantics(String name) {
    return '$name, Standardgruppe';
  }

  @override
  String get settingsSectionData => 'Daten';

  @override
  String get settingsBackupTile => 'Backup und Wiederherstellung';

  @override
  String get settingsBackupTileHint =>
      'Daten als Datei sichern, optional mit Passwort verschlüsselt, oder aus einer Datei wiederherstellen.';

  @override
  String get settingsSectionPrivacy => 'Datenschutz';

  @override
  String get settingsPrivacyOffline =>
      'Alle Daten bleiben auf deinem Gerät. neXart cook arbeitet offline, sammelt keine Telemetrie und überträgt von sich aus nichts an Dritte.';

  @override
  String get settingsPrivacyInternet =>
      'Das Internet wird nur genutzt, wenn du es ausdrücklich auslöst: beim Import eines Rezepts von einer Webseite, beim Nachschlagen eines Produkts über seinen Strichcode (nur die Nummer geht an Open Food Facts), bei der Online-Suche nach Produkten und Fotos (nur deine Suchwörter gehen an Open Food Facts bzw. Wikimedia Commons, Fotos werden von dort geladen) und beim Senden der Einkaufsliste an dein Bring!-Konto bzw. beim Abgleich mit deiner Bring!-Liste (dabei lädt die App auch Bring!s öffentliche Artikelnamen). Backups und Einkaufslisten gibst du sonst selbst über das Teilen-Menü weiter – du entscheidest, wohin. Der Abgleich im WLAN überträgt verschlüsselt nur zwischen deinen Handys im selben Netz.';

  @override
  String get settingsSectionLimits => 'Bekannte Einschränkungen';

  @override
  String get settingsLimitTimer =>
      'Läuft ein Timer ab, während die App geschlossen oder im Hintergrund ist, gibt es keine Benachrichtigung. Die Restzeit wird korrekt weitergerechnet, der Alarm erscheint aber erst, wenn du die App wieder öffnest.';

  @override
  String get settingsLimitOcr =>
      'Die Texterkennung bei Fotos und das Lesen von PDFs arbeiten heuristisch. Prüfe importierte Rezepte immer, bevor du sie speicherst.';

  @override
  String get settingsLimitBring =>
      'Bring! wird über seine inoffizielle Schnittstelle angesprochen. Ändert Bring! sie, kann das Senden ausfallen; dann hilft das Teilen-Menü. Bring! nimmt von anderen Apps sonst nur Rezept-Links an.';

  @override
  String get settingsLimitBackup =>
      'Es gibt keine automatische Sicherung und keine Synchronisierung zwischen Geräten. Erstelle regelmäßig ein Backup.';

  @override
  String get settingsSectionAbout => 'Über neXart cook';

  @override
  String get settingsAboutTagline =>
      'Rezepte, Wochenplan und Einkaufsliste – offline auf deinem Gerät.';

  @override
  String settingsAboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsLicenses => 'Open-Source-Lizenzen';

  @override
  String get settingsLicensesHint =>
      'Verwendete Bibliotheken, darunter Tesseract für die Texterkennung.';

  @override
  String get settingsWebConsent => 'Weblink-Import ohne Rückfrage';

  @override
  String get settingsWebConsentHint =>
      'Wenn aktiv, lädt der Weblink-Import die Webseite direkt, ohne vorher zu fragen. Sonst bestätigst du jeden Abruf.';

  @override
  String get settingsPrivacyScanner =>
      'Strichcodes und Texte auf Verpackungen liest die App aus Fotos, die du mit der Kamera-App deines Telefons machst, vollständig auf dem Gerät. Die App braucht dafür keine Kamera-Berechtigung und schickt weder Fotos noch Nutzungsdaten irgendwohin.';

  @override
  String get settingsProductConsent => 'Produktsuche ohne Rückfrage';

  @override
  String get settingsProductConsentHint =>
      'Wenn aktiv, schlägt der Produkt-Import die Nummer direkt bei Open Food Facts nach, ohne vorher zu fragen. Sonst bestätigst du jede Suche.';

  @override
  String get settingsOnlineConsent => 'Online-Suche ohne Rückfrage';

  @override
  String get settingsOnlineConsentHint =>
      'Wenn aktiv, schickt die Suche nach Produkten und Fotos deine Suchwörter ohne weitere Frage an Open Food Facts bzw. Wikimedia Commons.';

  @override
  String get settingsLimitProduct =>
      'Open Food Facts kennt nicht jedes Produkt, und die Angaben stammen von Freiwilligen: Namen können Tippfehler haben, Mengen fehlen. Eine Zubereitung liefert die Datenbank in der Regel nicht. Sie kommt aus der Texterkennung eines Fotos der Rückseite und muss geprüft werden. Strichcodes liest die App aus Fotos; bei unscharfen Aufnahmen hilft das Eintippen der Nummer.';

  @override
  String get settingsPrivacyVoice =>
      'Die Sprachsteuerung im Kochmodus nutzt ausschließlich die Spracherkennung auf dem Gerät und hört nur zu, solange sie dort eingeschaltet ist. Kein Ton verlässt das Handy.';

  @override
  String get shoppingTitle => 'Einkauf';

  @override
  String shoppingWeekLabel(int week) {
    return 'KW $week';
  }

  @override
  String shoppingWeekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get shoppingWeekCurrent => 'Aktuelle Woche';

  @override
  String get shoppingWeekPrevious => 'Vorherige Woche';

  @override
  String get shoppingWeekNext => 'Nächste Woche';

  @override
  String get shoppingWeekFollowPlan => 'Wie Wochenplan';

  @override
  String get shoppingWeekInfo =>
      'Reste aus früheren Mahlzeiten der aktuellen Woche werden angerechnet. Du kaufst nur, was wirklich fehlt.';

  @override
  String shoppingProgress(int done, int total) {
    return '$done von $total erledigt';
  }

  @override
  String get shoppingProgressAllDone => 'Alles erledigt';

  @override
  String get shoppingPantryButton => 'Vorrat verwalten';

  @override
  String get shoppingAddItem => 'Artikel hinzufügen';

  @override
  String get shoppingMenuClearChecked => 'Abgehakte entfernen';

  @override
  String get shoppingMenuUncheckAll => 'Alle Haken zurücksetzen';

  @override
  String get shoppingClearCheckedTitle => 'Abgehakte Artikel entfernen?';

  @override
  String get shoppingClearCheckedMessage =>
      'Abgehakte manuelle Artikel werden gelöscht. Abgehakte Artikel aus dem Wochenplan werden wieder als offen markiert, weil sie aus dem Wochenplan berechnet werden.';

  @override
  String get shoppingNothingChecked => 'Es ist nichts abgehakt.';

  @override
  String get shoppingClearedSnack => 'Abgehakte Artikel entfernt.';

  @override
  String get shoppingUncheckedSnack => 'Alle Haken zurückgesetzt.';

  @override
  String get shoppingSourceAuto => 'Aus dem Wochenplan';

  @override
  String get shoppingSourceManual => 'Manuell hinzugefügt';

  @override
  String get shoppingStatusOpen => 'offen';

  @override
  String get shoppingStatusDone => 'erledigt';

  @override
  String shoppingLineSemantics(String item, String status) {
    return '$item, $status';
  }

  @override
  String shoppingGroupOpen(int count) {
    return '$count offen';
  }

  @override
  String get shoppingEmptyTitle => 'Nichts zu kaufen';

  @override
  String get shoppingEmptyMessage =>
      'Plane Mahlzeiten im Wochenplan – dann erscheint hier, was dir fehlt.';

  @override
  String get shoppingEmptyManualHint =>
      'Du kannst auch eigene Artikel von Hand hinzufügen, zum Beispiel Zahnpasta oder Getränke.';

  @override
  String shoppingShareHeader(String weekLabel, String range) {
    return 'Einkaufsliste $weekLabel ($range)';
  }

  @override
  String get shoppingShareSubject => 'Einkaufsliste';

  @override
  String get shoppingShareNothing =>
      'Es gibt nichts zu teilen: Alle Artikel sind erledigt.';

  @override
  String get shoppingShareFailed =>
      'Die Liste konnte nicht geteilt werden. Bitte versuche es noch einmal.';

  @override
  String get shoppingDialogEditTitle => 'Artikel bearbeiten';

  @override
  String get shoppingFieldName => 'Name';

  @override
  String get shoppingFieldAmount => 'Menge (optional)';

  @override
  String get shoppingFieldAmountRequired => 'Menge';

  @override
  String get shoppingFieldAmountHint => 'z. B. 500 oder 1,5';

  @override
  String get shoppingFieldUnit => 'Einheit';

  @override
  String get shoppingFieldCategory => 'Warengruppe';

  @override
  String get shoppingErrorName => 'Bitte gib einen Namen ein.';

  @override
  String get shoppingErrorAmount =>
      'Bitte gib eine Zahl größer als 0 ein, z. B. 1,5 oder 1/2.';

  @override
  String get shoppingErrorAmountRequired =>
      'Bitte gib eine Menge größer als 0 ein.';

  @override
  String shoppingItemAdded(String name) {
    return '„$name“ hinzugefügt.';
  }

  @override
  String shoppingItemDeleted(String name) {
    return '„$name“ gelöscht.';
  }

  @override
  String shoppingItemActions(String name) {
    return 'Aktionen für $name';
  }

  @override
  String get shoppingPantryTitle => 'Vorrat';

  @override
  String get shoppingPantryInfo =>
      'Hier steht, was du zu Hause hast. Was du auf der Einkaufsliste abhakst, landet automatisch hier; beim Kochen wird es wieder abgezogen. Vorhandene Zutaten mindern den Einkaufsbedarf, wenn Name und Einheit zum Rezept passen (kg und g ja, Stück und g nein). Mit Haltbarkeitsdatum siehst du, was bald weg muss.';

  @override
  String get shoppingPantryEmptyTitle => 'Dein Vorrat ist leer';

  @override
  String get shoppingPantryEmptyMessage =>
      'Hier landet, was du auf der Einkaufsliste abhakst. Du kannst auch von Hand Zutaten hinzufügen, zum Beispiel 1 kg Mehl. Dann kaufst du sie nur, wenn sie wirklich fehlen.';

  @override
  String get shoppingPantryAdd => 'Zutat hinzufügen';

  @override
  String get shoppingPantryEditTitle => 'Vorrat bearbeiten';

  @override
  String get shoppingPantryNameHint => 'Wie in der Zutatenliste, z. B. „Mehl“';

  @override
  String shoppingPantryRemoved(String name) {
    return '„$name“ aus dem Vorrat entfernt.';
  }

  @override
  String get shoppingPantryBought => 'gekauft';

  @override
  String get shoppingSuggestIngredient => 'Zutat';

  @override
  String get shoppingSuggestEarlier => 'früher';

  @override
  String get shoppingSuggestRecipe => 'Rezept';

  @override
  String get shoppingQuickAddHint => 'Schnell hinzufügen, z. B. 2 l Milch';

  @override
  String get shoppingQuickAdd => 'Schnell hinzufügen';

  @override
  String shoppingQuickAddedOne(String name) {
    return '„$name“ hinzugefügt.';
  }

  @override
  String shoppingQuickAddedMany(int count) {
    return '$count Artikel hinzugefügt.';
  }

  @override
  String get shoppingStartMode => 'Einkaufen starten';

  @override
  String get shoppingModeTitle => 'Einkaufsmodus';

  @override
  String shoppingModeProgress(int done, int total) {
    return '$done von $total im Wagen';
  }

  @override
  String get shoppingModeAllDone => 'Alles im Wagen!';

  @override
  String shoppingModeDone(int count) {
    return 'Im Wagen ($count)';
  }

  @override
  String get shoppingModeFinish => 'Fertig';

  @override
  String get shoppingModeEmpty => 'Für diese Woche steht nichts auf der Liste.';

  @override
  String get shoppingAisleOrder => 'Reihenfolge im Laden';

  @override
  String get shoppingAisleOrderHint =>
      'Bring die Abteilungen in die Reihenfolge, in der du durch deinen Laden gehst. Liste und Einkaufsmodus folgen ihr.';

  @override
  String shoppingAisleUp(String name) {
    return '$name nach oben';
  }

  @override
  String shoppingAisleDown(String name) {
    return '$name nach unten';
  }

  @override
  String get shoppingAisleReset => 'Standard';

  @override
  String get pantryDueTitle => 'Bald fällig';

  @override
  String get pantryOtherTitle => 'Weiterer Vorrat';

  @override
  String get pantryExpiredHint =>
      'Abgelaufenes zählt nicht mehr für Einkaufsliste und Vorschläge. Ist es noch gut, ändere das Datum.';

  @override
  String pantryExpired(String date) {
    return 'abgelaufen am $date';
  }

  @override
  String get pantryExpiresToday => 'läuft heute ab';

  @override
  String get pantryExpiresTomorrow => 'läuft morgen ab';

  @override
  String pantryDaysLeft(int count) {
    return 'noch $count Tage';
  }

  @override
  String pantryBestBefore(String date) {
    return 'haltbar bis $date';
  }

  @override
  String get pantryExpiryLabel => 'Haltbar bis (optional)';

  @override
  String get pantryExpiry3Days => '3 Tage';

  @override
  String get pantryExpiry1Week => '1 Woche';

  @override
  String get pantryExpiry2Weeks => '2 Wochen';

  @override
  String get pantryExpiry1Month => '1 Monat';

  @override
  String get pantryExpiryPick => 'Datum …';

  @override
  String get pantryExpiryNone => 'Ohne Datum';

  @override
  String get pantryLeftoversTitle => 'Reste verwerten';

  @override
  String pantryLeftoversUses(String names) {
    return 'verbraucht $names';
  }

  @override
  String pantryLeftoversPlan(String name) {
    return 'Einplanen: $name';
  }

  @override
  String pantryLeftoversNone(String names) {
    return 'Noch kein passendes Rezept für $names.';
  }

  @override
  String get pantryLeftoversPlanned =>
      'Alles bald Fällige ist schon eingeplant.';

  @override
  String get shelfLifeTitle => 'Wie lange ist das haltbar?';

  @override
  String get shelfLifeIntro =>
      'Mit einem Datum erinnert dich die App rechtzeitig und schlägt passende Rezepte vor.';

  @override
  String get shelfLifeAction => 'Haltbarkeit eintragen';

  @override
  String get shelfLifeSnackAction => 'Haltbarkeit';

  @override
  String pantryLeftoversInPlan(String names) {
    return 'Schon eingeplant: $names';
  }

  @override
  String get syncTitle => 'Abgleich im WLAN';

  @override
  String get syncSubtitle => 'Mit einem anderen Handy im Haushalt';

  @override
  String get syncIntro =>
      'Gleicht Rezepte, Wochenplan, Einkauf, Vorrat und Personen mit einem anderen Handy ab. Beide müssen im selben WLAN sein; nichts geht ins Internet.';

  @override
  String get syncDeviceName => 'Name dieses Handys';

  @override
  String get syncWait => 'Auf das andere Handy warten';

  @override
  String get syncWaitHint => 'Auf einem der beiden Handys.';

  @override
  String get syncJoin => 'Mit wartendem Handy verbinden';

  @override
  String get syncJoinHint => 'Auf dem anderen Handy.';

  @override
  String get syncRules =>
      'Beim ersten Mal wird alles zusammengelegt. Danach wandern Änderungen und Löschungen mit. Wurde dasselbe auf beiden geändert, gilt beim Rezept die neuere Fassung, sonst im Zweifel das wartende Handy. Einstellungen bleiben auf jedem Handy.';

  @override
  String get syncWaiting => 'Warte auf das andere Handy …';

  @override
  String get syncWaitingHint =>
      'Wähle dort „Mit wartendem Handy verbinden“. Erscheint dieses Handy dort nicht, tippe dort diese Adresse ein:';

  @override
  String get syncNoAddress => 'Keine WLAN-Adresse gefunden. Ist das WLAN an?';

  @override
  String get syncSearching => 'Suche wartende Handys …';

  @override
  String get syncUnnamed => 'Handy';

  @override
  String get syncManualLabel => 'Adresse des anderen Handys';

  @override
  String get syncAddressError =>
      'Gib die Adresse so ein, wie sie das andere Handy zeigt, z. B. 192.168.1.23.';

  @override
  String get syncConnect => 'Verbinden';

  @override
  String get syncConnecting => 'Verbinde …';

  @override
  String get syncCompare => 'Zeigt das andere Handy dieselbe Zahl?';

  @override
  String get syncCompareHint =>
      'Nur wenn die Zahlen gleich sind, hört niemand mit.';

  @override
  String get syncCompareYes => 'Ja, abgleichen';

  @override
  String get syncCompareNo => 'Nein, abbrechen';

  @override
  String get syncWaitingConfirm =>
      'Warte auf die Bestätigung am anderen Handy …';

  @override
  String get syncRunning => 'Gleiche ab …';

  @override
  String syncDone(String name) {
    return 'Abgeglichen mit $name.';
  }

  @override
  String get syncNoChanges => 'Auf diesem Handy hat sich nichts geändert.';

  @override
  String get syncChangesHere => 'Auf diesem Handy:';

  @override
  String syncAdded(int count) {
    return '$count neu';
  }

  @override
  String syncChanged(int count) {
    return '$count geändert';
  }

  @override
  String syncRemoved(int count) {
    return '$count entfernt';
  }

  @override
  String get syncKindCategories => 'Warengruppen';

  @override
  String get syncKindPersons => 'Personen';

  @override
  String get syncKindRecipes => 'Rezepte';

  @override
  String get syncKindMeals => 'Mahlzeiten';

  @override
  String get syncKindShopping => 'Einkaufsartikel';

  @override
  String get syncKindChecks => 'Abgehakt';

  @override
  String get syncKindPantry => 'Vorrat';

  @override
  String get syncErrorUnreachable =>
      'Das andere Handy ist nicht erreichbar. Sind beide im selben WLAN, und wartet es noch?';

  @override
  String get syncErrorLost =>
      'Die Verbindung ist abgebrochen. Starte den Abgleich einfach noch einmal.';

  @override
  String get syncErrorCancelled => 'Das andere Handy hat abgebrochen.';

  @override
  String get syncErrorTimeout =>
      'Das andere Handy hat zu lange nicht geantwortet.';

  @override
  String get syncErrorProtocol =>
      'Die Gegenstelle versteht diesen Abgleich nicht. Haben beide Handys dieselbe Version von neXart cook?';

  @override
  String get syncErrorData =>
      'Die Daten ließen sich nicht zusammenführen. Auf diesem Handy wurde nichts geändert.';

  @override
  String get syncErrorFailed => 'Der Abgleich hat nicht geklappt.';
}
