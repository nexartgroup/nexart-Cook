import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @backupTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @backupIntro.
  ///
  /// In de, this message translates to:
  /// **'Ein Backup ist eine Datei mit all deinen Daten. Wo sie liegt, entscheidest du: automatisch in einem Ordner oder über das Teilen-Menü. neXart cook lädt nichts hoch.'**
  String get backupIntro;

  /// No description provided for @backupCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellen'**
  String get backupCreateTitle;

  /// No description provided for @backupIncludeImages.
  ///
  /// In de, this message translates to:
  /// **'Bilder einschließen'**
  String get backupIncludeImages;

  /// No description provided for @backupIncludeImagesHint.
  ///
  /// In de, this message translates to:
  /// **'Rezept- und Personenfotos. Ohne Bilder wird die Datei deutlich kleiner.'**
  String get backupIncludeImagesHint;

  /// No description provided for @backupFormat.
  ///
  /// In de, this message translates to:
  /// **'Format'**
  String get backupFormat;

  /// No description provided for @backupFormatCompressed.
  ///
  /// In de, this message translates to:
  /// **'Komprimiert (.json.gz)'**
  String get backupFormatCompressed;

  /// No description provided for @backupFormatReadable.
  ///
  /// In de, this message translates to:
  /// **'Lesbar (.json)'**
  String get backupFormatReadable;

  /// No description provided for @backupFormatHintCompressed.
  ///
  /// In de, this message translates to:
  /// **'Kleine Datei, empfohlen.'**
  String get backupFormatHintCompressed;

  /// No description provided for @backupFormatHintReadable.
  ///
  /// In de, this message translates to:
  /// **'Reiner Text (JSON), mit jedem Texteditor lesbar.'**
  String get backupFormatHintReadable;

  /// No description provided for @backupFormatEncryptedNote.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsselte Backups sind immer komprimiert.'**
  String get backupFormatEncryptedNote;

  /// No description provided for @backupEncrypt.
  ///
  /// In de, this message translates to:
  /// **'Mit Passwort verschlüsseln'**
  String get backupEncrypt;

  /// No description provided for @backupEncryptHint.
  ///
  /// In de, this message translates to:
  /// **'AES-256-GCM. Das Passwort wird nirgends gespeichert.'**
  String get backupEncryptHint;

  /// No description provided for @backupPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get backupPassword;

  /// No description provided for @backupPasswordRepeat.
  ///
  /// In de, this message translates to:
  /// **'Passwort wiederholen'**
  String get backupPasswordRepeat;

  /// No description provided for @backupPasswordShow.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get backupPasswordShow;

  /// No description provided for @backupPasswordHide.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get backupPasswordHide;

  /// No description provided for @backupPasswordTooShort.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort braucht mindestens {min} Zeichen.'**
  String backupPasswordTooShort(int min);

  /// No description provided for @backupPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get backupPasswordMismatch;

  /// No description provided for @backupPasswordWarning.
  ///
  /// In de, this message translates to:
  /// **'Ohne das Passwort ist das Backup nicht wiederherstellbar. Bewahre es sicher auf – es kann nicht zurückgesetzt werden.'**
  String get backupPasswordWarning;

  /// No description provided for @backupCreateButton.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellen und teilen'**
  String get backupCreateButton;

  /// No description provided for @backupCreating.
  ///
  /// In de, this message translates to:
  /// **'Backup wird erstellt …'**
  String get backupCreating;

  /// No description provided for @backupCreatedTitle.
  ///
  /// In de, this message translates to:
  /// **'Backup erstellt'**
  String get backupCreatedTitle;

  /// No description provided for @backupCreatedFile.
  ///
  /// In de, this message translates to:
  /// **'Datei: {name}'**
  String backupCreatedFile(String name);

  /// No description provided for @backupCreatedSize.
  ///
  /// In de, this message translates to:
  /// **'Größe: {size}'**
  String backupCreatedSize(String size);

  /// No description provided for @backupCreatedHint.
  ///
  /// In de, this message translates to:
  /// **'Hast du das Teilen-Menü geschlossen, ohne die Datei zu speichern? Dann teile sie noch einmal.'**
  String get backupCreatedHint;

  /// No description provided for @backupShareAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut teilen'**
  String get backupShareAgain;

  /// No description provided for @backupShareFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Backup wurde erstellt, konnte aber nicht über das Teilen-Menü weitergegeben werden. Bitte versuche es noch einmal.'**
  String get backupShareFailed;

  /// No description provided for @backupShareSubject.
  ///
  /// In de, this message translates to:
  /// **'neXart cook Backup'**
  String get backupShareSubject;

  /// No description provided for @backupCountRecipes.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept} other{{count} Rezepte}}'**
  String backupCountRecipes(int count);

  /// No description provided for @backupCountPersons.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person} other{{count} Personen}}'**
  String backupCountPersons(int count);

  /// No description provided for @backupCountPlanEntries.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag im Wochenplan} other{{count} Einträge im Wochenplan}}'**
  String backupCountPlanEntries(int count);

  /// No description provided for @backupCountImages.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Bild} other{{count} Bilder}}'**
  String backupCountImages(int count);

  /// No description provided for @backupCountShopping.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 manueller Einkaufsartikel} other{{count} manuelle Einkaufsartikel}}'**
  String backupCountShopping(int count);

  /// No description provided for @backupCountPantry.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Zutat im Vorrat} other{{count} Zutaten im Vorrat}}'**
  String backupCountPantry(int count);

  /// No description provided for @backupRestoreTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get backupRestoreTitle;

  /// No description provided for @backupRestoreIntro.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Backup-Datei: lesbar (.json), komprimiert (.json.gz) oder verschlüsselt. Die Art wird am Inhalt erkannt, nicht am Dateinamen.'**
  String get backupRestoreIntro;

  /// No description provided for @backupPickFile.
  ///
  /// In de, this message translates to:
  /// **'Backup-Datei auswählen'**
  String get backupPickFile;

  /// No description provided for @backupReading.
  ///
  /// In de, this message translates to:
  /// **'Backup wird gelesen …'**
  String get backupReading;

  /// No description provided for @backupPasswordDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort eingeben'**
  String get backupPasswordDialogTitle;

  /// No description provided for @backupPasswordDialogMessage.
  ///
  /// In de, this message translates to:
  /// **'Dieses Backup ist verschlüsselt. Gib das Passwort ein, mit dem es erstellt wurde.'**
  String get backupPasswordDialogMessage;

  /// No description provided for @backupPasswordUnlock.
  ///
  /// In de, this message translates to:
  /// **'Entschlüsseln'**
  String get backupPasswordUnlock;

  /// No description provided for @backupPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Das enthält das Backup'**
  String get backupPreviewTitle;

  /// No description provided for @backupPreviewFile.
  ///
  /// In de, this message translates to:
  /// **'Datei: {name}'**
  String backupPreviewFile(String name);

  /// No description provided for @backupKindJson.
  ///
  /// In de, this message translates to:
  /// **'lesbares JSON'**
  String get backupKindJson;

  /// No description provided for @backupKindGzip.
  ///
  /// In de, this message translates to:
  /// **'komprimiert (GZip)'**
  String get backupKindGzip;

  /// No description provided for @backupKindEncrypted.
  ///
  /// In de, this message translates to:
  /// **'verschlüsselt'**
  String get backupKindEncrypted;

  /// No description provided for @backupPreviewKind.
  ///
  /// In de, this message translates to:
  /// **'Erkannt als: {kind}'**
  String backupPreviewKind(String kind);

  /// No description provided for @backupReplaceWarningTitle.
  ///
  /// In de, this message translates to:
  /// **'Die aktuellen Daten werden ersetzt'**
  String get backupReplaceWarningTitle;

  /// No description provided for @backupReplaceWarning.
  ///
  /// In de, this message translates to:
  /// **'Alle Rezepte, Wochenpläne, Personen, Einkaufslisten, Vorräte und Einstellungen, die jetzt in der App sind, werden durch den Inhalt dieses Backups ersetzt. Das lässt sich nicht rückgängig machen. Tipp: Erstelle vorher ein Backup des aktuellen Stands.'**
  String get backupReplaceWarning;

  /// No description provided for @backupReplaceButton.
  ///
  /// In de, this message translates to:
  /// **'Daten ersetzen'**
  String get backupReplaceButton;

  /// No description provided for @backupConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle Daten ersetzen?'**
  String get backupConfirmTitle;

  /// No description provided for @backupConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Daten in der App werden durch das Backup ersetzt. Das kann nicht rückgängig gemacht werden.'**
  String get backupConfirmMessage;

  /// No description provided for @backupConfirmButton.
  ///
  /// In de, this message translates to:
  /// **'Jetzt ersetzen'**
  String get backupConfirmButton;

  /// No description provided for @backupRestoring.
  ///
  /// In de, this message translates to:
  /// **'Daten werden wiederhergestellt …'**
  String get backupRestoring;

  /// No description provided for @backupRestoreDoneTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung abgeschlossen'**
  String get backupRestoreDoneTitle;

  /// No description provided for @backupRestoreDoneMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine Daten wurden aus dem Backup geladen.'**
  String get backupRestoreDoneMessage;

  /// No description provided for @backupRestoreDoneSnack.
  ///
  /// In de, this message translates to:
  /// **'Backup wiederhergestellt.'**
  String get backupRestoreDoneSnack;

  /// No description provided for @backupUnchanged.
  ///
  /// In de, this message translates to:
  /// **'Deine bisherigen Daten sind unverändert.'**
  String get backupUnchanged;

  /// No description provided for @backupReloadFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Daten wurden wiederhergestellt, konnten aber nicht neu geladen werden. Bitte starte die App neu.'**
  String get backupReloadFailed;

  /// No description provided for @backupReadFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Das Backup konnte nicht gelesen werden'**
  String get backupReadFailedTitle;

  /// No description provided for @backupCreateFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Das Backup konnte nicht erstellt werden'**
  String get backupCreateFailedTitle;

  /// No description provided for @backupRestoreFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung fehlgeschlagen'**
  String get backupRestoreFailedTitle;

  /// No description provided for @autoBackupTitle.
  ///
  /// In de, this message translates to:
  /// **'Automatische Sicherung'**
  String get autoBackupTitle;

  /// No description provided for @autoBackupIntro.
  ///
  /// In de, this message translates to:
  /// **'Beim Öffnen und Verlassen sichert die App in einen Ordner auf diesem Handy, wenn sich etwas geändert hat. Die letzten 7 Sicherungen bleiben. Sie sind nicht verschlüsselt.'**
  String get autoBackupIntro;

  /// No description provided for @autoBackupEnable.
  ///
  /// In de, this message translates to:
  /// **'Automatisch sichern'**
  String get autoBackupEnable;

  /// No description provided for @autoBackupDaily.
  ///
  /// In de, this message translates to:
  /// **'Täglich'**
  String get autoBackupDaily;

  /// No description provided for @autoBackupWeekly.
  ///
  /// In de, this message translates to:
  /// **'Wöchentlich'**
  String get autoBackupWeekly;

  /// No description provided for @autoBackupFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner für die Sicherungen'**
  String get autoBackupFolder;

  /// No description provided for @autoBackupNoFolder.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Ordner'**
  String get autoBackupNoFolder;

  /// No description provided for @autoBackupChangeFolder.
  ///
  /// In de, this message translates to:
  /// **'Ändern'**
  String get autoBackupChangeFolder;

  /// No description provided for @autoBackupNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt sichern'**
  String get autoBackupNow;

  /// No description provided for @autoBackupNever.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts gesichert.'**
  String get autoBackupNever;

  /// No description provided for @autoBackupLast.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gesichert: {time}'**
  String autoBackupLast(String time);

  /// No description provided for @autoBackupSaved.
  ///
  /// In de, this message translates to:
  /// **'Gesichert.'**
  String get autoBackupSaved;

  /// No description provided for @autoBackupUnchanged.
  ///
  /// In de, this message translates to:
  /// **'Seit der letzten Sicherung hat sich nichts geändert.'**
  String get autoBackupUnchanged;

  /// No description provided for @autoBackupFolderGone.
  ///
  /// In de, this message translates to:
  /// **'Der Ordner ist nicht mehr erreichbar. Wähle ihn neu.'**
  String get autoBackupFolderGone;

  /// No description provided for @autoBackupFailed.
  ///
  /// In de, this message translates to:
  /// **'Die letzte Sicherung hat nicht geklappt. Prüfe den Speicherplatz und den Ordner.'**
  String get autoBackupFailed;

  /// No description provided for @autoBackupPickFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Ordnerauswahl ist nicht verfügbar.'**
  String get autoBackupPickFailed;

  /// No description provided for @autoBackupExisting.
  ///
  /// In de, this message translates to:
  /// **'Sicherungen im Ordner'**
  String get autoBackupExisting;

  /// No description provided for @autoBackupRestore.
  ///
  /// In de, this message translates to:
  /// **'Zurückholen'**
  String get autoBackupRestore;

  /// No description provided for @autoBackupRestoreTitle.
  ///
  /// In de, this message translates to:
  /// **'Stand vom {time} zurückholen?'**
  String autoBackupRestoreTitle(String time);

  /// No description provided for @autoBackupRestoreNote.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten in der App werden durch diesen Stand ersetzt. Der jetzige Stand wird vorher gesichert, du kannst also zurück.'**
  String get autoBackupRestoreNote;

  /// No description provided for @autoBackupSafetyFailed.
  ///
  /// In de, this message translates to:
  /// **'Der jetzige Stand ließ sich nicht sichern. Es wurde nichts geändert.'**
  String get autoBackupSafetyFailed;

  /// No description provided for @bringSendButton.
  ///
  /// In de, this message translates to:
  /// **'An Bring! senden'**
  String get bringSendButton;

  /// No description provided for @bringConnectTitle.
  ///
  /// In de, this message translates to:
  /// **'Mit Bring! verbinden'**
  String get bringConnectTitle;

  /// No description provided for @bringConnectIntro.
  ///
  /// In de, this message translates to:
  /// **'Melde dich mit deinem Bring!-Konto an. E-Mail und Passwort gehen nur an Bring! (api.getbring.com).'**
  String get bringConnectIntro;

  /// No description provided for @bringConnectGoogleHint.
  ///
  /// In de, this message translates to:
  /// **'Hast du dein Konto über Google oder Apple angelegt, lege zuerst in der Bring!-App ein Passwort fest.'**
  String get bringConnectGoogleHint;

  /// No description provided for @bringEmailLabel.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get bringEmailLabel;

  /// No description provided for @bringPasswordLabel.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get bringPasswordLabel;

  /// No description provided for @bringShowPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get bringShowPassword;

  /// No description provided for @bringHidePassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get bringHidePassword;

  /// No description provided for @bringFieldRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ausfüllen.'**
  String get bringFieldRequired;

  /// No description provided for @bringConnectAction.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get bringConnectAction;

  /// No description provided for @bringConnecting.
  ///
  /// In de, this message translates to:
  /// **'Melde an …'**
  String get bringConnecting;

  /// No description provided for @bringListsTitle.
  ///
  /// In de, this message translates to:
  /// **'Bring!-Liste wählen'**
  String get bringListsTitle;

  /// No description provided for @bringListsHint.
  ///
  /// In de, this message translates to:
  /// **'In diese Liste legt neXart cook die Artikel.'**
  String get bringListsHint;

  /// No description provided for @bringListsLoading.
  ///
  /// In de, this message translates to:
  /// **'Lade Listen …'**
  String get bringListsLoading;

  /// No description provided for @bringListsEmpty.
  ///
  /// In de, this message translates to:
  /// **'In deinem Bring!-Konto wurde keine Liste gefunden. Lege in der Bring!-App eine Liste an.'**
  String get bringListsEmpty;

  /// No description provided for @bringSending.
  ///
  /// In de, this message translates to:
  /// **'Sende an Bring! („{list}“) …'**
  String bringSending(String list);

  /// No description provided for @bringSent.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Artikel} other{{count} Artikel}} an Bring! gesendet („{list}“).'**
  String bringSent(int count, String list);

  /// No description provided for @bringSendFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Senden an Bring! fehlgeschlagen'**
  String get bringSendFailedTitle;

  /// No description provided for @bringShareInstead.
  ///
  /// In de, this message translates to:
  /// **'Stattdessen teilen'**
  String get bringShareInstead;

  /// No description provided for @bringErrorInvalidCredentials.
  ///
  /// In de, this message translates to:
  /// **'E-Mail oder Passwort stimmen nicht. Prüfe beides in der Bring!-App.'**
  String get bringErrorInvalidCredentials;

  /// No description provided for @bringErrorInvalidEmail.
  ///
  /// In de, this message translates to:
  /// **'Die E-Mail-Adresse ist ungültig.'**
  String get bringErrorInvalidEmail;

  /// No description provided for @bringErrorAuthExpired.
  ///
  /// In de, this message translates to:
  /// **'Die Anmeldung bei Bring! ist abgelaufen. Bitte melde dich neu an.'**
  String get bringErrorAuthExpired;

  /// No description provided for @bringErrorOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Internetverbindung. Bring! ist nur mit Netz erreichbar.'**
  String get bringErrorOffline;

  /// No description provided for @bringErrorTimeout.
  ///
  /// In de, this message translates to:
  /// **'Bring! antwortet nicht. Versuche es später noch einmal.'**
  String get bringErrorTimeout;

  /// No description provided for @bringErrorSecure.
  ///
  /// In de, this message translates to:
  /// **'Die sichere Verbindung zu Bring! ist fehlgeschlagen. Prüfe Datum und Uhrzeit deines Geräts und das Netzwerk.'**
  String get bringErrorSecure;

  /// No description provided for @bringErrorRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Anfragen an Bring!. Warte kurz und versuche es erneut.'**
  String get bringErrorRateLimited;

  /// No description provided for @bringErrorServer.
  ///
  /// In de, this message translates to:
  /// **'Bring! hat gerade ein Problem. Versuche es später noch einmal.'**
  String get bringErrorServer;

  /// No description provided for @bringErrorUnexpected.
  ///
  /// In de, this message translates to:
  /// **'Bring! hat die Anfrage nicht angenommen. Vielleicht hat Bring! seine Schnittstelle geändert. Du kannst die Liste stattdessen über das Teilen-Menü schicken.'**
  String get bringErrorUnexpected;

  /// No description provided for @bringErrorUnexpectedCode.
  ///
  /// In de, this message translates to:
  /// **'Bring! hat die Anfrage nicht angenommen (Fehlercode {code}). Vielleicht hat Bring! seine Schnittstelle geändert. Du kannst die Liste stattdessen über das Teilen-Menü schicken.'**
  String bringErrorUnexpectedCode(int code);

  /// No description provided for @bringSettingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Bring!'**
  String get bringSettingsTitle;

  /// No description provided for @bringSettingsIntro.
  ///
  /// In de, this message translates to:
  /// **'Schicke deine Einkaufsliste mit einem Tipp in eine Bring!-Liste. Du meldest dich einmal mit deinem Bring!-Konto an, danach bleibt die Verbindung bestehen. Bring! wird nur auf deine Aktion hin angesprochen.'**
  String get bringSettingsIntro;

  /// No description provided for @bringSettingsConnectedAs.
  ///
  /// In de, this message translates to:
  /// **'Verbunden als {email}'**
  String bringSettingsConnectedAs(String email);

  /// No description provided for @bringSettingsList.
  ///
  /// In de, this message translates to:
  /// **'Liste: {list}'**
  String bringSettingsList(String list);

  /// No description provided for @bringSettingsNoList.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Liste gewählt.'**
  String get bringSettingsNoList;

  /// No description provided for @bringSettingsConnect.
  ///
  /// In de, this message translates to:
  /// **'Mit Bring! verbinden'**
  String get bringSettingsConnect;

  /// No description provided for @bringSettingsChooseList.
  ///
  /// In de, this message translates to:
  /// **'Liste wählen'**
  String get bringSettingsChooseList;

  /// No description provided for @bringSettingsDisconnect.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get bringSettingsDisconnect;

  /// No description provided for @bringDisconnectTitle.
  ///
  /// In de, this message translates to:
  /// **'Von Bring! abmelden?'**
  String get bringDisconnectTitle;

  /// No description provided for @bringDisconnectMessage.
  ///
  /// In de, this message translates to:
  /// **'Das Konto wird von diesem Gerät entfernt. Deine Bring!-Listen bleiben unverändert.'**
  String get bringDisconnectMessage;

  /// No description provided for @bringDisconnected.
  ///
  /// In de, this message translates to:
  /// **'Von Bring! abgemeldet.'**
  String get bringDisconnected;

  /// No description provided for @bringRememberLabel.
  ///
  /// In de, this message translates to:
  /// **'Verbunden bleiben'**
  String get bringRememberLabel;

  /// No description provided for @bringRememberHint.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort wird verschlüsselt auf diesem Gerät gespeichert (nicht in Backups), damit die Verbindung nie abreißt. Du kannst es jederzeit in den Einstellungen entfernen.'**
  String get bringRememberHint;

  /// No description provided for @bringChangeListShort.
  ///
  /// In de, this message translates to:
  /// **'Liste ändern'**
  String get bringChangeListShort;

  /// No description provided for @bringSettingsPasswordStored.
  ///
  /// In de, this message translates to:
  /// **'Verbunden bleiben: Das Passwort ist verschlüsselt auf diesem Gerät gespeichert.'**
  String get bringSettingsPasswordStored;

  /// No description provided for @bringSettingsPasswordNotStored.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort ist nicht gespeichert. Läuft die Anmeldung irgendwann ab, musst du dich neu anmelden.'**
  String get bringSettingsPasswordNotStored;

  /// No description provided for @bringSettingsForgetPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort entfernen'**
  String get bringSettingsForgetPassword;

  /// No description provided for @bringPasswordForgotten.
  ///
  /// In de, this message translates to:
  /// **'Passwort entfernt. Die Verbindung bleibt, bis Bring! die Anmeldung beendet.'**
  String get bringPasswordForgotten;

  /// No description provided for @bringCompareMenu.
  ///
  /// In de, this message translates to:
  /// **'Mit Bring! abgleichen'**
  String get bringCompareMenu;

  /// No description provided for @bringCompareButton.
  ///
  /// In de, this message translates to:
  /// **'Abgleichen'**
  String get bringCompareButton;

  /// No description provided for @bringCompareTitle.
  ///
  /// In de, this message translates to:
  /// **'Bring!-Abgleich'**
  String get bringCompareTitle;

  /// No description provided for @bringCompareList.
  ///
  /// In de, this message translates to:
  /// **'Bring!-Liste „{list}“'**
  String bringCompareList(String list);

  /// No description provided for @bringCompareSynced.
  ///
  /// In de, this message translates to:
  /// **'Beide Listen passen zusammen.'**
  String get bringCompareSynced;

  /// No description provided for @bringCompareMissing.
  ///
  /// In de, this message translates to:
  /// **'Fehlt in Bring! ({count})'**
  String bringCompareMissing(int count);

  /// No description provided for @bringCompareSend.
  ///
  /// In de, this message translates to:
  /// **'An Bring! senden'**
  String get bringCompareSend;

  /// No description provided for @bringCompareDone.
  ///
  /// In de, this message translates to:
  /// **'In Bring! schon erledigt ({count})'**
  String bringCompareDone(int count);

  /// No description provided for @bringCompareCheck.
  ///
  /// In de, this message translates to:
  /// **'Hier abhaken'**
  String get bringCompareCheck;

  /// No description provided for @bringCompareOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur in Bring! ({count})'**
  String bringCompareOnly(int count);

  /// No description provided for @bringCompareTake.
  ///
  /// In de, this message translates to:
  /// **'In meine Liste übernehmen'**
  String get bringCompareTake;

  /// No description provided for @bringCompareBoth.
  ///
  /// In de, this message translates to:
  /// **'Auf beiden Listen ({count})'**
  String bringCompareBoth(int count);

  /// No description provided for @bringCompareChecked.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Artikel abgehakt.} other{{count} Artikel abgehakt.}}'**
  String bringCompareChecked(int count);

  /// No description provided for @bringCompareTaken.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Artikel übernommen.} other{{count} Artikel übernommen.}}'**
  String bringCompareTaken(int count);

  /// No description provided for @appName.
  ///
  /// In de, this message translates to:
  /// **'neXart cook'**
  String get appName;

  /// No description provided for @navRecipes.
  ///
  /// In de, this message translates to:
  /// **'Rezepte'**
  String get navRecipes;

  /// No description provided for @navPlan.
  ///
  /// In de, this message translates to:
  /// **'Plan'**
  String get navPlan;

  /// No description provided for @navShopping.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get navShopping;

  /// No description provided for @navHousehold.
  ///
  /// In de, this message translates to:
  /// **'Haushalt'**
  String get navHousehold;

  /// No description provided for @navSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// No description provided for @actionSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get actionEdit;

  /// No description provided for @actionClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get actionClose;

  /// No description provided for @actionOk.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get actionOk;

  /// No description provided for @actionBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get actionBack;

  /// No description provided for @actionNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get actionNext;

  /// No description provided for @actionAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get actionAdd;

  /// No description provided for @actionDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get actionDone;

  /// No description provided for @actionRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get actionRetry;

  /// No description provided for @actionShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get actionShare;

  /// No description provided for @actionContinue.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get actionContinue;

  /// No description provided for @actionUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get actionUndo;

  /// No description provided for @actionSearch.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get actionSearch;

  /// No description provided for @actionRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get actionRemove;

  /// No description provided for @actionApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get actionApply;

  /// No description provided for @actionReset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get actionReset;

  /// No description provided for @actionCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get actionCopy;

  /// No description provided for @actionOpen.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get actionOpen;

  /// No description provided for @actionImport.
  ///
  /// In de, this message translates to:
  /// **'Importieren'**
  String get actionImport;

  /// No description provided for @actionExport.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get actionExport;

  /// No description provided for @actionConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get actionConfirm;

  /// No description provided for @actionYes.
  ///
  /// In de, this message translates to:
  /// **'Ja'**
  String get actionYes;

  /// No description provided for @actionNo.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get actionNo;

  /// No description provided for @actionSelect.
  ///
  /// In de, this message translates to:
  /// **'Auswählen'**
  String get actionSelect;

  /// No description provided for @actionMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get actionMore;

  /// No description provided for @actionClear.
  ///
  /// In de, this message translates to:
  /// **'Leeren'**
  String get actionClear;

  /// No description provided for @actionPaste.
  ///
  /// In de, this message translates to:
  /// **'Einfügen'**
  String get actionPaste;

  /// No description provided for @actionDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get actionDiscard;

  /// No description provided for @commonLoading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get commonLoading;

  /// No description provided for @commonOptional.
  ///
  /// In de, this message translates to:
  /// **'optional'**
  String get commonOptional;

  /// No description provided for @commonNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get commonNone;

  /// No description provided for @commonAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get commonAll;

  /// No description provided for @commonToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get commonToday;

  /// No description provided for @commonTomorrow.
  ///
  /// In de, this message translates to:
  /// **'Morgen'**
  String get commonTomorrow;

  /// No description provided for @commonYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get commonYesterday;

  /// No description provided for @commonUnsavedChangesTitle.
  ///
  /// In de, this message translates to:
  /// **'Änderungen verwerfen?'**
  String get commonUnsavedChangesTitle;

  /// No description provided for @commonUnsavedChangesMessage.
  ///
  /// In de, this message translates to:
  /// **'Du hast ungespeicherte Änderungen. Wenn du die Seite verlässt, gehen sie verloren.'**
  String get commonUnsavedChangesMessage;

  /// No description provided for @commonKeepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get commonKeepEditing;

  /// No description provided for @commonDiscardChanges.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get commonDiscardChanges;

  /// No description provided for @commonSavedSnack.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert.'**
  String get commonSavedSnack;

  /// No description provided for @commonDeletedSnack.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht.'**
  String get commonDeletedSnack;

  /// No description provided for @commonCopiedSnack.
  ///
  /// In de, this message translates to:
  /// **'In die Zwischenablage kopiert.'**
  String get commonCopiedSnack;

  /// No description provided for @durationMinutes.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min.'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHours.
  ///
  /// In de, this message translates to:
  /// **'{hours} Std.'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In de, this message translates to:
  /// **'{hours} Std. {minutes} Min.'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationSeconds.
  ///
  /// In de, this message translates to:
  /// **'{seconds} Sek.'**
  String durationSeconds(int seconds);

  /// Countdown im Format MM:SS oder H:MM:SS
  ///
  /// In de, this message translates to:
  /// **'{time}'**
  String durationClock(String time);

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen. Bitte versuche es noch einmal.'**
  String get errorGeneric;

  /// No description provided for @errorStorage.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht gespeichert werden. Bitte prüfe den freien Speicherplatz und versuche es erneut.'**
  String get errorStorage;

  /// No description provided for @errorStorageFull.
  ///
  /// In de, this message translates to:
  /// **'Der Speicher deines Geräts ist voll. Bitte schaffe Platz und versuche es erneut.'**
  String get errorStorageFull;

  /// No description provided for @errorDatabaseTooNew.
  ///
  /// In de, this message translates to:
  /// **'Die gespeicherten Daten stammen aus einer neueren Version von neXart cook. Bitte aktualisiere die App.'**
  String get errorDatabaseTooNew;

  /// No description provided for @errorDatabaseOpen.
  ///
  /// In de, this message translates to:
  /// **'Die Daten konnten nicht geöffnet werden. Starte die App neu. Wenn das Problem bleibt, stelle ein Backup wieder her.'**
  String get errorDatabaseOpen;

  /// No description provided for @errorImage.
  ///
  /// In de, this message translates to:
  /// **'Das Bild konnte nicht verarbeitet werden. Bitte wähle ein anderes Bild.'**
  String get errorImage;

  /// No description provided for @errorFileRead.
  ///
  /// In de, this message translates to:
  /// **'Die Datei konnte nicht gelesen werden.'**
  String get errorFileRead;

  /// No description provided for @errorFileTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß.'**
  String get errorFileTooLarge;

  /// No description provided for @errorBackupUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Die Backup-Datei ist beschädigt oder unvollständig und kann nicht gelesen werden.'**
  String get errorBackupUnreadable;

  /// No description provided for @errorBackupNotABackup.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei ist kein neXart-cook-Backup.'**
  String get errorBackupNotABackup;

  /// No description provided for @errorBackupUnsupportedVersion.
  ///
  /// In de, this message translates to:
  /// **'Dieses Backup stammt aus einer nicht unterstützten Version. Bitte aktualisiere die App.'**
  String get errorBackupUnsupportedVersion;

  /// No description provided for @errorBackupPasswordRequired.
  ///
  /// In de, this message translates to:
  /// **'Dieses Backup ist verschlüsselt. Bitte gib das Passwort ein.'**
  String get errorBackupPasswordRequired;

  /// No description provided for @errorBackupWrongPassword.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort ist falsch, oder das Backup wurde verändert.'**
  String get errorBackupWrongPassword;

  /// No description provided for @errorBackupInvalidData.
  ///
  /// In de, this message translates to:
  /// **'Das Backup enthält ungültige oder widersprüchliche Daten. Es wurde nichts verändert.'**
  String get errorBackupInvalidData;

  /// No description provided for @errorExchangeUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Die Rezeptdatei kann nicht gelesen werden.'**
  String get errorExchangeUnreadable;

  /// No description provided for @errorExchangeNotARecipeFile.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei enthält keine neXart-cook-Rezepte.'**
  String get errorExchangeNotARecipeFile;

  /// No description provided for @errorExchangeUnsupportedVersion.
  ///
  /// In de, this message translates to:
  /// **'Diese Rezeptdatei stammt aus einer nicht unterstützten Version.'**
  String get errorExchangeUnsupportedVersion;

  /// No description provided for @errorExchangeEncrypted.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsselte Dateien sind nur für Backups möglich. Bitte importiere sie unter Einstellungen > Backup.'**
  String get errorExchangeEncrypted;

  /// No description provided for @errorWebOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Internetverbindung. Du kannst das Rezept stattdessen als Text einfügen oder manuell erfassen.'**
  String get errorWebOffline;

  /// No description provided for @errorWebTimeout.
  ///
  /// In de, this message translates to:
  /// **'Die Webseite antwortet nicht. Bitte versuche es später noch einmal.'**
  String get errorWebTimeout;

  /// No description provided for @errorWebInvalidUrl.
  ///
  /// In de, this message translates to:
  /// **'Das ist keine gültige Webadresse.'**
  String get errorWebInvalidUrl;

  /// No description provided for @errorWebHttp.
  ///
  /// In de, this message translates to:
  /// **'Die Webseite konnte nicht geladen werden (Fehler {code}).'**
  String errorWebHttp(int code);

  /// No description provided for @errorWebTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Webseite ist zu groß für den Import.'**
  String get errorWebTooLarge;

  /// No description provided for @errorWebNotHtml.
  ///
  /// In de, this message translates to:
  /// **'Unter dieser Adresse liegt keine Webseite.'**
  String get errorWebNotHtml;

  /// No description provided for @errorWebSecure.
  ///
  /// In de, this message translates to:
  /// **'Die sichere Verbindung zur Webseite ist fehlgeschlagen.'**
  String get errorWebSecure;

  /// No description provided for @errorPdfEncrypted.
  ///
  /// In de, this message translates to:
  /// **'Dieses PDF ist passwortgeschützt und kann nicht gelesen werden.'**
  String get errorPdfEncrypted;

  /// No description provided for @errorPdfNoText.
  ///
  /// In de, this message translates to:
  /// **'In diesem PDF wurde kein Text gefunden. Es besteht vermutlich nur aus Bildern. Fotografiere das Rezept stattdessen ab.'**
  String get errorPdfNoText;

  /// No description provided for @errorPdfInvalid.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei ist kein lesbares PDF.'**
  String get errorPdfInvalid;

  /// No description provided for @errorOcrUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Die Texterkennung ist auf diesem Gerät nicht verfügbar.'**
  String get errorOcrUnavailable;

  /// No description provided for @errorOcrFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Texterkennung ist fehlgeschlagen. Bitte versuche es mit einem schärferen Foto.'**
  String get errorOcrFailed;

  /// No description provided for @errorOcrNoText.
  ///
  /// In de, this message translates to:
  /// **'Im Foto wurde kein Text erkannt.'**
  String get errorOcrNoText;

  /// No description provided for @errorImportEmpty.
  ///
  /// In de, this message translates to:
  /// **'Es wurde kein Text zum Importieren gefunden.'**
  String get errorImportEmpty;

  /// No description provided for @errorRecipeInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept enthält Fehler und kann so nicht gespeichert werden.'**
  String get errorRecipeInvalid;

  /// No description provided for @shellResumeCooking.
  ///
  /// In de, this message translates to:
  /// **'Kochen fortsetzen'**
  String get shellResumeCooking;

  /// No description provided for @shellResumeCookingSubtitle.
  ///
  /// In de, this message translates to:
  /// **'{recipe} · Schritt {step} von {total}'**
  String shellResumeCookingSubtitle(String recipe, int step, int total);

  /// No description provided for @shellStartupError.
  ///
  /// In de, this message translates to:
  /// **'neXart cook konnte nicht gestartet werden.'**
  String get shellStartupError;

  /// No description provided for @semanticsTimerTape.
  ///
  /// In de, this message translates to:
  /// **'Klebeband-Dekoration'**
  String get semanticsTimerTape;

  /// No description provided for @navHome.
  ///
  /// In de, this message translates to:
  /// **'Start'**
  String get navHome;

  /// No description provided for @navMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get navMore;

  /// No description provided for @cookingScreenLabel.
  ///
  /// In de, this message translates to:
  /// **'Kochmodus'**
  String get cookingScreenLabel;

  /// No description provided for @cookingStepOf.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step} von {total}'**
  String cookingStepOf(int step, int total);

  /// No description provided for @cookingProgressLabel.
  ///
  /// In de, this message translates to:
  /// **'Kochfortschritt'**
  String get cookingProgressLabel;

  /// No description provided for @cookingProgressValue.
  ///
  /// In de, this message translates to:
  /// **'{percent} %'**
  String cookingProgressValue(int percent);

  /// No description provided for @cookingMinimize.
  ///
  /// In de, this message translates to:
  /// **'Minimieren – Kochen läuft weiter'**
  String get cookingMinimize;

  /// No description provided for @cookingMenuTooltip.
  ///
  /// In de, this message translates to:
  /// **'Kochmodus-Menü'**
  String get cookingMenuTooltip;

  /// No description provided for @cookingMenuServings.
  ///
  /// In de, this message translates to:
  /// **'Portionen ändern'**
  String get cookingMenuServings;

  /// No description provided for @cookingMenuPause.
  ///
  /// In de, this message translates to:
  /// **'Kochvorgang pausieren'**
  String get cookingMenuPause;

  /// No description provided for @cookingMenuResume.
  ///
  /// In de, this message translates to:
  /// **'Kochvorgang fortsetzen'**
  String get cookingMenuResume;

  /// No description provided for @cookingMenuOverview.
  ///
  /// In de, this message translates to:
  /// **'Schrittübersicht'**
  String get cookingMenuOverview;

  /// No description provided for @cookingMenuCancel.
  ///
  /// In de, this message translates to:
  /// **'Kochvorgang beenden'**
  String get cookingMenuCancel;

  /// No description provided for @cookingQuickTapHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen für den nächsten Schritt'**
  String get cookingQuickTapHint;

  /// No description provided for @cookingNextStepSemantics.
  ///
  /// In de, this message translates to:
  /// **'Zum nächsten Schritt'**
  String get cookingNextStepSemantics;

  /// No description provided for @cookingLastStepHint.
  ///
  /// In de, this message translates to:
  /// **'Letzter Schritt – tippe unten auf „Fertig“, um abzuschließen.'**
  String get cookingLastStepHint;

  /// No description provided for @cookingIngredientsTitle.
  ///
  /// In de, this message translates to:
  /// **'Zutaten für diesen Schritt'**
  String get cookingIngredientsTitle;

  /// No description provided for @cookingTimerTitle.
  ///
  /// In de, this message translates to:
  /// **'Timer'**
  String get cookingTimerTitle;

  /// No description provided for @cookingTimerStart.
  ///
  /// In de, this message translates to:
  /// **'Timer starten'**
  String get cookingTimerStart;

  /// No description provided for @cookingTimerPause.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get cookingTimerPause;

  /// No description provided for @cookingTimerResume.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get cookingTimerResume;

  /// No description provided for @cookingTimerReset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get cookingTimerReset;

  /// No description provided for @cookingTimerPlusMinute.
  ///
  /// In de, this message translates to:
  /// **'+1 Min.'**
  String get cookingTimerPlusMinute;

  /// No description provided for @cookingTimerPlusMinuteSemantics.
  ///
  /// In de, this message translates to:
  /// **'Eine Minute hinzufügen'**
  String get cookingTimerPlusMinuteSemantics;

  /// No description provided for @cookingTimerRestart.
  ///
  /// In de, this message translates to:
  /// **'Neu starten'**
  String get cookingTimerRestart;

  /// No description provided for @cookingTimerStatusIdle.
  ///
  /// In de, this message translates to:
  /// **'Bereit'**
  String get cookingTimerStatusIdle;

  /// No description provided for @cookingTimerStatusRunning.
  ///
  /// In de, this message translates to:
  /// **'Läuft'**
  String get cookingTimerStatusRunning;

  /// No description provided for @cookingTimerStatusPaused.
  ///
  /// In de, this message translates to:
  /// **'Pausiert'**
  String get cookingTimerStatusPaused;

  /// No description provided for @cookingTimerStatusFinished.
  ///
  /// In de, this message translates to:
  /// **'Abgelaufen'**
  String get cookingTimerStatusFinished;

  /// No description provided for @cookingTimerExpiredConfirm.
  ///
  /// In de, this message translates to:
  /// **'Abgelaufen – bestätigen'**
  String get cookingTimerExpiredConfirm;

  /// No description provided for @cookingTimerRemaining.
  ///
  /// In de, this message translates to:
  /// **'Restzeit {time}'**
  String cookingTimerRemaining(String time);

  /// No description provided for @cookingTimerBarLabel.
  ///
  /// In de, this message translates to:
  /// **'Weitere Timer'**
  String get cookingTimerBarLabel;

  /// No description provided for @cookingTimerChipStep.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step}'**
  String cookingTimerChipStep(int step);

  /// No description provided for @cookingTimerChipJump.
  ///
  /// In de, this message translates to:
  /// **'Zu Schritt {step} springen'**
  String cookingTimerChipJump(int step);

  /// No description provided for @cookingPausedLabel.
  ///
  /// In de, this message translates to:
  /// **'Pausiert'**
  String get cookingPausedLabel;

  /// No description provided for @cookingPausedTitle.
  ///
  /// In de, this message translates to:
  /// **'Kochvorgang pausiert'**
  String get cookingPausedTitle;

  /// No description provided for @cookingPausedMessage.
  ///
  /// In de, this message translates to:
  /// **'Laufende Timer stehen still, bis du fortsetzt.'**
  String get cookingPausedMessage;

  /// No description provided for @cookingAlertTitle.
  ///
  /// In de, this message translates to:
  /// **'Timer abgelaufen!'**
  String get cookingAlertTitle;

  /// No description provided for @cookingAlertMore.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 weiterer Timer wartet auf Bestätigung} other{{count} weitere Timer warten auf Bestätigung}}'**
  String cookingAlertMore(int count);

  /// No description provided for @cookingAlertSemantics.
  ///
  /// In de, this message translates to:
  /// **'Timer abgelaufen. Schritt {step}: {text}'**
  String cookingAlertSemantics(int step, String text);

  /// No description provided for @cookingOverviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Schritte'**
  String get cookingOverviewTitle;

  /// No description provided for @cookingOverviewDone.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get cookingOverviewDone;

  /// No description provided for @cookingOverviewCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktueller Schritt'**
  String get cookingOverviewCurrent;

  /// No description provided for @cookingOverviewUpcoming.
  ///
  /// In de, this message translates to:
  /// **'Noch offen'**
  String get cookingOverviewUpcoming;

  /// No description provided for @cookingOverviewTimerIdle.
  ///
  /// In de, this message translates to:
  /// **'Timer {duration}'**
  String cookingOverviewTimerIdle(String duration);

  /// No description provided for @cookingOverviewTimerRunning.
  ///
  /// In de, this message translates to:
  /// **'Timer läuft · {time}'**
  String cookingOverviewTimerRunning(String time);

  /// No description provided for @cookingOverviewTimerPaused.
  ///
  /// In de, this message translates to:
  /// **'Timer pausiert · {time}'**
  String cookingOverviewTimerPaused(String time);

  /// No description provided for @cookingOverviewTimerFinished.
  ///
  /// In de, this message translates to:
  /// **'Timer abgelaufen'**
  String get cookingOverviewTimerFinished;

  /// No description provided for @cookingServingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Menge anpassen'**
  String get cookingServingsTitle;

  /// No description provided for @cookingServingsQuestion.
  ///
  /// In de, this message translates to:
  /// **'Wie viel möchtest du kochen?'**
  String get cookingServingsQuestion;

  /// No description provided for @cookingServingsRecipeYield.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept ergibt {amount}.'**
  String cookingServingsRecipeYield(String amount);

  /// No description provided for @cookingServingsLess.
  ///
  /// In de, this message translates to:
  /// **'Weniger'**
  String get cookingServingsLess;

  /// No description provided for @cookingServingsMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get cookingServingsMore;

  /// No description provided for @cookingServingsCurrent.
  ///
  /// In de, this message translates to:
  /// **'Menge: {amount}'**
  String cookingServingsCurrent(String amount);

  /// No description provided for @cookingStartTitle.
  ///
  /// In de, this message translates to:
  /// **'Kochen starten'**
  String get cookingStartTitle;

  /// No description provided for @cookingStartConfirm.
  ///
  /// In de, this message translates to:
  /// **'Kochen starten'**
  String get cookingStartConfirm;

  /// No description provided for @cookingNoStepsTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Zubereitungsschritte'**
  String get cookingNoStepsTitle;

  /// No description provided for @cookingNoStepsMessage.
  ///
  /// In de, this message translates to:
  /// **'„{recipe}“ hat noch keine Schritte. Ergänze zuerst die Zubereitung im Rezept, dann kannst du Schritt für Schritt kochen.'**
  String cookingNoStepsMessage(String recipe);

  /// No description provided for @cookingRunningTitle.
  ///
  /// In de, this message translates to:
  /// **'Es läuft bereits ein Kochvorgang'**
  String get cookingRunningTitle;

  /// No description provided for @cookingRunningMessage.
  ///
  /// In de, this message translates to:
  /// **'Du kochst gerade „{current}“ (Schritt {step} von {total}). Wenn du „{recipe}“ neu startest, gehen Fortschritt und Timer des laufenden Kochvorgangs verloren.'**
  String cookingRunningMessage(
    String current,
    int step,
    int total,
    String recipe,
  );

  /// No description provided for @cookingRunningContinue.
  ///
  /// In de, this message translates to:
  /// **'Aktuellen fortsetzen'**
  String get cookingRunningContinue;

  /// No description provided for @cookingRunningRestart.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen und neu starten'**
  String get cookingRunningRestart;

  /// No description provided for @cookingCancelTitle.
  ///
  /// In de, this message translates to:
  /// **'Kochvorgang beenden?'**
  String get cookingCancelTitle;

  /// No description provided for @cookingCancelMessage.
  ///
  /// In de, this message translates to:
  /// **'Fortschritt und alle Timer von „{recipe}“ werden verworfen. Das Rezept wird nicht als gekocht vermerkt.'**
  String cookingCancelMessage(String recipe);

  /// No description provided for @cookingCancelConfirm.
  ///
  /// In de, this message translates to:
  /// **'Beenden'**
  String get cookingCancelConfirm;

  /// No description provided for @cookingFinishTitle.
  ///
  /// In de, this message translates to:
  /// **'Guten Appetit!'**
  String get cookingFinishTitle;

  /// No description provided for @cookingFinishMessage.
  ///
  /// In de, this message translates to:
  /// **'„{recipe}“ ist fertig und wurde als gekocht vermerkt.'**
  String cookingFinishMessage(String recipe);

  /// No description provided for @cookingFinishBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur App'**
  String get cookingFinishBack;

  /// No description provided for @cookingPantryUsed.
  ///
  /// In de, this message translates to:
  /// **'Vorrat angepasst: {count, plural, =1{1 Zutat} other{{count} Zutaten}} abgezogen.'**
  String cookingPantryUsed(int count);

  /// No description provided for @cookingPantryUndo.
  ///
  /// In de, this message translates to:
  /// **'Vorrat zurücksetzen'**
  String get cookingPantryUndo;

  /// No description provided for @cookingPantryRestored.
  ///
  /// In de, this message translates to:
  /// **'Vorrat wiederhergestellt.'**
  String get cookingPantryRestored;

  /// No description provided for @cookingVoiceOn.
  ///
  /// In de, this message translates to:
  /// **'Sprachsteuerung einschalten'**
  String get cookingVoiceOn;

  /// No description provided for @cookingVoiceOff.
  ///
  /// In de, this message translates to:
  /// **'Sprachsteuerung ausschalten'**
  String get cookingVoiceOff;

  /// No description provided for @cookingVoiceHint.
  ///
  /// In de, this message translates to:
  /// **'Sag „weiter“, „zurück“ oder „Timer starten“'**
  String get cookingVoiceHint;

  /// No description provided for @cookingVoiceHeard.
  ///
  /// In de, this message translates to:
  /// **'Verstanden: {command}'**
  String cookingVoiceHeard(String command);

  /// No description provided for @cookingVoiceNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get cookingVoiceNext;

  /// No description provided for @cookingVoiceBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get cookingVoiceBack;

  /// No description provided for @cookingVoiceStartTimer.
  ///
  /// In de, this message translates to:
  /// **'Timer starten'**
  String get cookingVoiceStartTimer;

  /// No description provided for @cookingVoicePauseTimer.
  ///
  /// In de, this message translates to:
  /// **'Timer anhalten'**
  String get cookingVoicePauseTimer;

  /// No description provided for @cookingVoiceResumeTimer.
  ///
  /// In de, this message translates to:
  /// **'Timer fortsetzen'**
  String get cookingVoiceResumeTimer;

  /// No description provided for @cookingVoiceAddMinute.
  ///
  /// In de, this message translates to:
  /// **'Plus eine Minute'**
  String get cookingVoiceAddMinute;

  /// No description provided for @cookingVoiceStopAlarm.
  ///
  /// In de, this message translates to:
  /// **'Alarm aus'**
  String get cookingVoiceStopAlarm;

  /// No description provided for @cookingVoiceUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Handy gibt es keine Spracherkennung, die ohne Internet arbeitet.'**
  String get cookingVoiceUnsupported;

  /// No description provided for @cookingVoicePermission.
  ///
  /// In de, this message translates to:
  /// **'Ohne Mikrofon geht die Sprachsteuerung nicht. Erlaube es in den Android-Einstellungen der App.'**
  String get cookingVoicePermission;

  /// No description provided for @cookingVoiceLanguage.
  ///
  /// In de, this message translates to:
  /// **'Das Sprachpaket fehlt noch. Bestätige den Download, den Android anbietet, und schalte die Sprachsteuerung danach noch einmal ein.'**
  String get cookingVoiceLanguage;

  /// No description provided for @cookingVoiceFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Spracherkennung hat aufgehört. Du kannst sie wieder einschalten.'**
  String get cookingVoiceFailed;

  /// No description provided for @editorTitleNew.
  ///
  /// In de, this message translates to:
  /// **'Neues Rezept'**
  String get editorTitleNew;

  /// No description provided for @editorTitleEdit.
  ///
  /// In de, this message translates to:
  /// **'Rezept bearbeiten'**
  String get editorTitleEdit;

  /// No description provided for @editorSectionBasics.
  ///
  /// In de, this message translates to:
  /// **'Grunddaten'**
  String get editorSectionBasics;

  /// No description provided for @editorName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get editorName;

  /// No description provided for @editorNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get editorNameRequired;

  /// No description provided for @editorDescription.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung (optional)'**
  String get editorDescription;

  /// No description provided for @editorSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle (optional)'**
  String get editorSource;

  /// No description provided for @editorSourceHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Omas Kochbuch oder Webadresse'**
  String get editorSourceHint;

  /// No description provided for @editorImage.
  ///
  /// In de, this message translates to:
  /// **'Bild'**
  String get editorImage;

  /// No description provided for @editorImageNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Bild'**
  String get editorImageNone;

  /// No description provided for @editorImagePreview.
  ///
  /// In de, this message translates to:
  /// **'Rezeptbild'**
  String get editorImagePreview;

  /// No description provided for @editorImageCamera.
  ///
  /// In de, this message translates to:
  /// **'Kamera'**
  String get editorImageCamera;

  /// No description provided for @editorImageGallery.
  ///
  /// In de, this message translates to:
  /// **'Galerie'**
  String get editorImageGallery;

  /// No description provided for @editorImageFile.
  ///
  /// In de, this message translates to:
  /// **'Datei'**
  String get editorImageFile;

  /// No description provided for @editorImageRemove.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get editorImageRemove;

  /// No description provided for @editorSectionYield.
  ///
  /// In de, this message translates to:
  /// **'Menge und Dauer'**
  String get editorSectionYield;

  /// No description provided for @editorYieldAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get editorYieldAmount;

  /// No description provided for @editorYieldUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get editorYieldUnit;

  /// No description provided for @editorYieldHelp.
  ///
  /// In de, this message translates to:
  /// **'Was das Rezept ergibt, z. B. bei TK-Pizza: 2 Stück.'**
  String get editorYieldHelp;

  /// No description provided for @editorYieldInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Menge größer als 0 eingeben.'**
  String get editorYieldInvalid;

  /// No description provided for @editorScaling.
  ///
  /// In de, this message translates to:
  /// **'Skalierung'**
  String get editorScaling;

  /// No description provided for @editorDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer in Minuten (optional)'**
  String get editorDuration;

  /// No description provided for @editorDurationDerived.
  ///
  /// In de, this message translates to:
  /// **'Leer lassen, um die Summe der Timer zu nutzen: {duration}.'**
  String editorDurationDerived(String duration);

  /// No description provided for @editorDurationNoTimers.
  ///
  /// In de, this message translates to:
  /// **'Leer lassen: Ohne Timer in den Schritten wird keine Dauer angezeigt.'**
  String get editorDurationNoTimers;

  /// No description provided for @editorTags.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get editorTags;

  /// No description provided for @editorTagInput.
  ///
  /// In de, this message translates to:
  /// **'Tag hinzufügen'**
  String get editorTagInput;

  /// No description provided for @editorTagAdd.
  ///
  /// In de, this message translates to:
  /// **'Tag übernehmen'**
  String get editorTagAdd;

  /// No description provided for @editorTagRemove.
  ///
  /// In de, this message translates to:
  /// **'Tag {tag} entfernen'**
  String editorTagRemove(String tag);

  /// No description provided for @editorTagSuggestions.
  ///
  /// In de, this message translates to:
  /// **'Vorhandene Tags'**
  String get editorTagSuggestions;

  /// No description provided for @editorDiets.
  ///
  /// In de, this message translates to:
  /// **'Ernährungsformen'**
  String get editorDiets;

  /// No description provided for @editorDietsHelp.
  ///
  /// In de, this message translates to:
  /// **'Welche Ernährungsformen erfüllt dieses Rezept?'**
  String get editorDietsHelp;

  /// No description provided for @editorNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen (optional)'**
  String get editorNotes;

  /// No description provided for @editorIngredients.
  ///
  /// In de, this message translates to:
  /// **'Zutaten'**
  String get editorIngredients;

  /// No description provided for @editorIngredientNumber.
  ///
  /// In de, this message translates to:
  /// **'Zutat {number}'**
  String editorIngredientNumber(int number);

  /// No description provided for @editorIngredientUnnamed.
  ///
  /// In de, this message translates to:
  /// **'Zutat ohne Namen'**
  String get editorIngredientUnnamed;

  /// No description provided for @editorIngredientName.
  ///
  /// In de, this message translates to:
  /// **'Name der Zutat'**
  String get editorIngredientName;

  /// No description provided for @editorIngredientAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get editorIngredientAmount;

  /// No description provided for @editorIngredientUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get editorIngredientUnit;

  /// No description provided for @editorIngredientCategory.
  ///
  /// In de, this message translates to:
  /// **'Warengruppe'**
  String get editorIngredientCategory;

  /// No description provided for @editorIngredientNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get editorIngredientNote;

  /// No description provided for @editorIngredientAdd.
  ///
  /// In de, this message translates to:
  /// **'Zutat hinzufügen'**
  String get editorIngredientAdd;

  /// No description provided for @editorIngredientsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Zutaten. Füge die erste Zutat hinzu.'**
  String get editorIngredientsEmpty;

  /// No description provided for @editorIngredientDelete.
  ///
  /// In de, this message translates to:
  /// **'Zutat löschen'**
  String get editorIngredientDelete;

  /// No description provided for @editorIngredientDeleted.
  ///
  /// In de, this message translates to:
  /// **'Zutat „{name}“ gelöscht.'**
  String editorIngredientDeleted(String name);

  /// No description provided for @editorMissingAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge prüfen: Beim Import wurde keine Menge erkannt.'**
  String get editorMissingAmount;

  /// No description provided for @editorRowActions.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {label}'**
  String editorRowActions(String label);

  /// No description provided for @editorMoveUp.
  ///
  /// In de, this message translates to:
  /// **'Nach oben'**
  String get editorMoveUp;

  /// No description provided for @editorMoveDown.
  ///
  /// In de, this message translates to:
  /// **'Nach unten'**
  String get editorMoveDown;

  /// No description provided for @editorConversion.
  ///
  /// In de, this message translates to:
  /// **'Umrechnung (optional)'**
  String get editorConversion;

  /// No description provided for @editorConversionHelp.
  ///
  /// In de, this message translates to:
  /// **'Nur nötig, wenn Schritte eine andere Einheit nutzen als die Zutatenliste, z. B. 1 Zehe = 5 g.'**
  String get editorConversionHelp;

  /// No description provided for @editorConversionUnit.
  ///
  /// In de, this message translates to:
  /// **'1 Einheit entspricht'**
  String get editorConversionUnit;

  /// No description provided for @editorConversionGrams.
  ///
  /// In de, this message translates to:
  /// **'Gramm'**
  String get editorConversionGrams;

  /// No description provided for @editorConversionAdd.
  ///
  /// In de, this message translates to:
  /// **'Umrechnung hinzufügen'**
  String get editorConversionAdd;

  /// No description provided for @editorConversionRemove.
  ///
  /// In de, this message translates to:
  /// **'Umrechnung entfernen'**
  String get editorConversionRemove;

  /// No description provided for @editorSteps.
  ///
  /// In de, this message translates to:
  /// **'Zubereitungsschritte'**
  String get editorSteps;

  /// No description provided for @editorStepNumber.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number}'**
  String editorStepNumber(int number);

  /// No description provided for @editorStepText.
  ///
  /// In de, this message translates to:
  /// **'Was ist zu tun?'**
  String get editorStepText;

  /// No description provided for @editorStepTimer.
  ///
  /// In de, this message translates to:
  /// **'Timer (optional)'**
  String get editorStepTimer;

  /// No description provided for @editorStepMinutes.
  ///
  /// In de, this message translates to:
  /// **'Min.'**
  String get editorStepMinutes;

  /// No description provided for @editorStepSeconds.
  ///
  /// In de, this message translates to:
  /// **'Sek.'**
  String get editorStepSeconds;

  /// No description provided for @editorStepAdd.
  ///
  /// In de, this message translates to:
  /// **'Schritt hinzufügen'**
  String get editorStepAdd;

  /// No description provided for @editorStepsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Schritte. Füge den ersten Schritt hinzu.'**
  String get editorStepsEmpty;

  /// No description provided for @editorStepDelete.
  ///
  /// In de, this message translates to:
  /// **'Schritt löschen'**
  String get editorStepDelete;

  /// No description provided for @editorStepDeleted.
  ///
  /// In de, this message translates to:
  /// **'Schritt gelöscht.'**
  String get editorStepDeleted;

  /// No description provided for @editorStepIngredients.
  ///
  /// In de, this message translates to:
  /// **'Zutaten in diesem Schritt'**
  String get editorStepIngredients;

  /// No description provided for @editorStepIngredientsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Zutaten in diesem Schritt.'**
  String get editorStepIngredientsEmpty;

  /// No description provided for @editorStepAddIngredient.
  ///
  /// In de, this message translates to:
  /// **'Zutat aus dem Rezept hinzufügen'**
  String get editorStepAddIngredient;

  /// No description provided for @editorStepPickTitle.
  ///
  /// In de, this message translates to:
  /// **'Zutat auswählen'**
  String get editorStepPickTitle;

  /// No description provided for @editorStepPickHint.
  ///
  /// In de, this message translates to:
  /// **'Zur Auswahl stehen nur die Zutaten dieses Rezepts.'**
  String get editorStepPickHint;

  /// No description provided for @editorStepPickOpen.
  ///
  /// In de, this message translates to:
  /// **'noch {quantity} offen'**
  String editorStepPickOpen(String quantity);

  /// No description provided for @editorStepPickDone.
  ///
  /// In de, this message translates to:
  /// **'vollständig verbraucht'**
  String get editorStepPickDone;

  /// No description provided for @editorStepPickAllAdded.
  ///
  /// In de, this message translates to:
  /// **'Alle Zutaten des Rezepts sind schon in diesem Schritt.'**
  String get editorStepPickAllAdded;

  /// No description provided for @editorStepNeedIngredients.
  ///
  /// In de, this message translates to:
  /// **'Lege zuerst Zutaten an, um sie Schritten zuzuordnen.'**
  String get editorStepNeedIngredients;

  /// No description provided for @editorUseRemove.
  ///
  /// In de, this message translates to:
  /// **'{name} aus diesem Schritt entfernen'**
  String editorUseRemove(String name);

  /// No description provided for @editorUseAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get editorUseAmount;

  /// No description provided for @editorUseUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get editorUseUnit;

  /// No description provided for @editorConsumptionTitle.
  ///
  /// In de, this message translates to:
  /// **'Zutatenverbrauch'**
  String get editorConsumptionTitle;

  /// No description provided for @editorConsumptionIntro.
  ///
  /// In de, this message translates to:
  /// **'Jede Zutat soll in den Schritten genau einmal vollständig verbraucht werden. Hier siehst du live, wie es gerade aussieht.'**
  String get editorConsumptionIntro;

  /// No description provided for @editorConsumptionNoIngredients.
  ///
  /// In de, this message translates to:
  /// **'Füge Zutaten hinzu, um den Verbrauch zu prüfen.'**
  String get editorConsumptionNoIngredients;

  /// No description provided for @editorConsumptionExact.
  ///
  /// In de, this message translates to:
  /// **'Vollständig verbraucht'**
  String get editorConsumptionExact;

  /// No description provided for @editorConsumptionUnder.
  ///
  /// In de, this message translates to:
  /// **'Zu wenig verbraucht'**
  String get editorConsumptionUnder;

  /// No description provided for @editorConsumptionOver.
  ///
  /// In de, this message translates to:
  /// **'Zu viel verbraucht'**
  String get editorConsumptionOver;

  /// No description provided for @editorConsumptionUnused.
  ///
  /// In de, this message translates to:
  /// **'Nicht verwendet'**
  String get editorConsumptionUnused;

  /// No description provided for @editorConsumptionAmounts.
  ///
  /// In de, this message translates to:
  /// **'Soll {planned} · Ist {actual}'**
  String editorConsumptionAmounts(String planned, String actual);

  /// No description provided for @editorConsumptionAllOk.
  ///
  /// In de, this message translates to:
  /// **'Alle Zutaten werden vollständig verbraucht.'**
  String get editorConsumptionAllOk;

  /// No description provided for @editorConsumptionBlocked.
  ///
  /// In de, this message translates to:
  /// **'Diese Fehler verhindern das Speichern:'**
  String get editorConsumptionBlocked;

  /// No description provided for @editorConsumptionWarnings.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept kann trotzdem gespeichert werden. Nicht oder nur teilweise verbrauchte Zutaten führen aber zu Abweichungen bei Bestand und Einkaufsliste.'**
  String get editorConsumptionWarnings;

  /// No description provided for @editorAutoAssign.
  ///
  /// In de, this message translates to:
  /// **'Automatisch zuordnen'**
  String get editorAutoAssign;

  /// No description provided for @editorAutoAssignHelp.
  ///
  /// In de, this message translates to:
  /// **'Ordnet noch nicht verbrauchte Mengen passenden Schritten zu. Du kannst alles danach ändern.'**
  String get editorAutoAssignHelp;

  /// No description provided for @editorAutoAssignDone.
  ///
  /// In de, this message translates to:
  /// **'Zuordnung vorgeschlagen. Bitte prüfe die Schritte.'**
  String get editorAutoAssignDone;

  /// No description provided for @editorAutoAssignNothing.
  ///
  /// In de, this message translates to:
  /// **'Es gibt nichts zuzuordnen.'**
  String get editorAutoAssignNothing;

  /// No description provided for @editorAutoAssignNeedSteps.
  ///
  /// In de, this message translates to:
  /// **'Lege zuerst Schritte an.'**
  String get editorAutoAssignNeedSteps;

  /// No description provided for @editorStatusErrors.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Fehler} other{{count} Fehler}}'**
  String editorStatusErrors(int count);

  /// No description provided for @editorStatusWarnings.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Hinweis} other{{count} Hinweise}}'**
  String editorStatusWarnings(int count);

  /// No description provided for @editorStatusOk.
  ///
  /// In de, this message translates to:
  /// **'Alles in Ordnung'**
  String get editorStatusOk;

  /// No description provided for @editorStatusShow.
  ///
  /// In de, this message translates to:
  /// **'Zum Zutatenverbrauch springen'**
  String get editorStatusShow;

  /// No description provided for @editorSaveBlocked.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Speichern nicht möglich: Bitte behebe zuerst den Fehler.} other{Speichern nicht möglich: Bitte behebe zuerst die {count} Fehler.}}'**
  String editorSaveBlocked(int count);

  /// No description provided for @editorSaved.
  ///
  /// In de, this message translates to:
  /// **'Rezept „{name}“ gespeichert.'**
  String editorSaved(String name);

  /// No description provided for @editorImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüfen'**
  String get editorImportTitle;

  /// No description provided for @editorImportIntro.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept wurde automatisch erkannt. Prüfe die Angaben, bevor du speicherst.'**
  String get editorImportIntro;

  /// No description provided for @editorImportTitleNotFound.
  ///
  /// In de, this message translates to:
  /// **'Der Rezeptname wurde nicht erkannt. Bitte trage ihn ein.'**
  String get editorImportTitleNotFound;

  /// No description provided for @editorImportNoIngredients.
  ///
  /// In de, this message translates to:
  /// **'Es wurden keine Zutaten erkannt. Bitte ergänze sie.'**
  String get editorImportNoIngredients;

  /// No description provided for @editorImportNoSteps.
  ///
  /// In de, this message translates to:
  /// **'Es wurden keine Zubereitungsschritte erkannt. Bitte ergänze sie.'**
  String get editorImportNoSteps;

  /// No description provided for @editorImportYieldNotFound.
  ///
  /// In de, this message translates to:
  /// **'Die Menge wurde nicht erkannt. Es wurden 2 Portionen angenommen, bitte prüfen.'**
  String get editorImportYieldNotFound;

  /// No description provided for @editorImportAmountMissing.
  ///
  /// In de, this message translates to:
  /// **'Bei „{name}“ wurde keine Menge erkannt. Bitte trage sie ein.'**
  String editorImportAmountMissing(String name);

  /// No description provided for @editorImportTruncated.
  ///
  /// In de, this message translates to:
  /// **'Der Text war sehr lang und wurde gekürzt. Prüfe, ob alles dabei ist.'**
  String get editorImportTruncated;

  /// No description provided for @editorImportPartial.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept konnte nur teilweise erkannt werden. Bitte prüfe alle Angaben sorgfältig.'**
  String get editorImportPartial;

  /// No description provided for @editorIssueMissingName.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept braucht einen Namen.'**
  String get editorIssueMissingName;

  /// No description provided for @editorIssueInvalidYield.
  ///
  /// In de, this message translates to:
  /// **'Die Menge des Rezepts muss größer als 0 sein und eine gültige Einheit haben.'**
  String get editorIssueInvalidYield;

  /// No description provided for @editorIssueIngredientMissingName.
  ///
  /// In de, this message translates to:
  /// **'Eine Zutat hat keinen Namen.'**
  String get editorIssueIngredientMissingName;

  /// No description provided for @editorIssueIngredientInvalidAmount.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ braucht eine Menge größer als 0.'**
  String editorIssueIngredientInvalidAmount(String name);

  /// No description provided for @editorIssueIngredientInvalidUnit.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ hat keine gültige Einheit.'**
  String editorIssueIngredientInvalidUnit(String name);

  /// No description provided for @editorIssueDuplicateIngredient.
  ///
  /// In de, this message translates to:
  /// **'Die Zutat „{name}“ ist doppelt vorhanden. Bitte lösche sie und lege sie neu an.'**
  String editorIssueDuplicateIngredient(String name);

  /// No description provided for @editorIssueStepEmptyText.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step} hat keinen Text.'**
  String editorIssueStepEmptyText(int step);

  /// No description provided for @editorIssueStepInvalidTimer.
  ///
  /// In de, this message translates to:
  /// **'Der Timer in Schritt {step} muss länger als 0 Sekunden dauern.'**
  String editorIssueStepInvalidTimer(int step);

  /// No description provided for @editorIssueStepUnknownIngredient.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step} verwendet eine Zutat, die es im Rezept nicht gibt.'**
  String editorIssueStepUnknownIngredient(int step);

  /// No description provided for @editorIssueStepInvalidUseAmount.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step}: Bei „{name}“ fehlt eine gültige Menge.'**
  String editorIssueStepInvalidUseAmount(int step, String name);

  /// No description provided for @editorIssueStepInvalidUseUnit.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step}: Bei „{name}“ ist die Einheit ungültig.'**
  String editorIssueStepInvalidUseUnit(int step, String name);

  /// No description provided for @editorIssueStepIncompatibleUnit.
  ///
  /// In de, this message translates to:
  /// **'Schritt {step}: „{name}“ steht in der Zutatenliste mit {expected}. {actual} lässt sich damit nicht verrechnen. Wähle eine passende Einheit oder hinterlege bei der Zutat eine Umrechnung.'**
  String editorIssueStepIncompatibleUnit(
    int step,
    String name,
    String expected,
    String actual,
  );

  /// No description provided for @editorIssueOverused.
  ///
  /// In de, this message translates to:
  /// **'„{name}“: In den Schritten werden {actual} verbraucht, im Rezept sind aber nur {expected} angegeben.'**
  String editorIssueOverused(String name, String actual, String expected);

  /// No description provided for @editorIssueUnderused.
  ///
  /// In de, this message translates to:
  /// **'„{name}“: Von {expected} werden in den Schritten erst {actual} verbraucht.'**
  String editorIssueUnderused(String name, String expected, String actual);

  /// No description provided for @editorIssueUnused.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird in keinem Schritt verwendet.'**
  String editorIssueUnused(String name);

  /// No description provided for @editorFieldRequired.
  ///
  /// In de, this message translates to:
  /// **'Pflichtfeld'**
  String get editorFieldRequired;

  /// No description provided for @editorAmountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Zahl größer als 0 eingeben'**
  String get editorAmountInvalid;

  /// No description provided for @editorIngredientDetails.
  ///
  /// In de, this message translates to:
  /// **'Warengruppe, Notiz, Umrechnung'**
  String get editorIngredientDetails;

  /// No description provided for @editorDurationSuffix.
  ///
  /// In de, this message translates to:
  /// **'Min.'**
  String get editorDurationSuffix;

  /// No description provided for @homeToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get homeToday;

  /// No description provided for @homeNextMeal.
  ///
  /// In de, this message translates to:
  /// **'Als Nächstes'**
  String get homeNextMeal;

  /// No description provided for @homeNextMealWhen.
  ///
  /// In de, this message translates to:
  /// **'{day}, {slot}'**
  String homeNextMealWhen(String day, String slot);

  /// No description provided for @homeNothingPlannedToday.
  ///
  /// In de, this message translates to:
  /// **'Für heute ist noch nichts geplant.'**
  String get homeNothingPlannedToday;

  /// No description provided for @homePlanMeal.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit planen'**
  String get homePlanMeal;

  /// No description provided for @homeSlotEmpty.
  ///
  /// In de, this message translates to:
  /// **'Nichts geplant'**
  String get homeSlotEmpty;

  /// No description provided for @homeCook.
  ///
  /// In de, this message translates to:
  /// **'Kochen'**
  String get homeCook;

  /// No description provided for @homeEntryLine.
  ///
  /// In de, this message translates to:
  /// **'{recipe} · {quantity}'**
  String homeEntryLine(String recipe, String quantity);

  /// No description provided for @homeWeekTitle.
  ///
  /// In de, this message translates to:
  /// **'Woche {week}'**
  String homeWeekTitle(int week);

  /// No description provided for @homeWeekProgress.
  ///
  /// In de, this message translates to:
  /// **'{planned} von {total} Mahlzeiten geplant'**
  String homeWeekProgress(int planned, int total);

  /// No description provided for @homeDaySemantics.
  ///
  /// In de, this message translates to:
  /// **'{day}: {count, plural, =0{nichts geplant} =1{eine Mahlzeit geplant} other{{count} Mahlzeiten geplant}}'**
  String homeDaySemantics(String day, int count);

  /// No description provided for @homeShoppingTitle.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get homeShoppingTitle;

  /// No description provided for @homeShoppingOpen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Alles besorgt} =1{1 Artikel offen} other{{count} Artikel offen}}'**
  String homeShoppingOpen(int count);

  /// No description provided for @homeShoppingEmpty.
  ///
  /// In de, this message translates to:
  /// **'Die Liste ist leer. Sobald du Mahlzeiten planst, entsteht sie automatisch.'**
  String get homeShoppingEmpty;

  /// No description provided for @homeShoppingOpenList.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsliste öffnen'**
  String get homeShoppingOpenList;

  /// No description provided for @homeRecentTitle.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gekocht'**
  String get homeRecentTitle;

  /// No description provided for @homeRecentEmpty.
  ///
  /// In de, this message translates to:
  /// **'Sobald du ein Rezept gekocht hast, erscheint es hier.'**
  String get homeRecentEmpty;

  /// No description provided for @homeCookingNow.
  ///
  /// In de, this message translates to:
  /// **'Du kochst gerade'**
  String get homeCookingNow;

  /// No description provided for @homeCookingAlert.
  ///
  /// In de, this message translates to:
  /// **'Ein Timer ist abgelaufen'**
  String get homeCookingAlert;

  /// No description provided for @homeQuickActions.
  ///
  /// In de, this message translates to:
  /// **'Schnell starten'**
  String get homeQuickActions;

  /// No description provided for @homeAddRecipe.
  ///
  /// In de, this message translates to:
  /// **'Rezept hinzufügen'**
  String get homeAddRecipe;

  /// No description provided for @homeImportRecipe.
  ///
  /// In de, this message translates to:
  /// **'Rezept importieren'**
  String get homeImportRecipe;

  /// No description provided for @homeFirstRunTitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei neXart cook'**
  String get homeFirstRunTitle;

  /// No description provided for @homeFirstRunMessage.
  ///
  /// In de, this message translates to:
  /// **'Lege dein erstes Rezept an oder importiere eines aus Text, PDF, Weblink oder Foto. Danach planst du die Woche und kochst Schritt für Schritt.'**
  String get homeFirstRunMessage;

  /// No description provided for @homeFirstRunButton.
  ///
  /// In de, this message translates to:
  /// **'Erstes Rezept anlegen'**
  String get homeFirstRunButton;

  /// No description provided for @moreTitle.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get moreTitle;

  /// No description provided for @moreHousehold.
  ///
  /// In de, this message translates to:
  /// **'Haushalt und Personen'**
  String get moreHousehold;

  /// No description provided for @moreHouseholdSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wer isst mit, was darf nicht auf den Teller?'**
  String get moreHouseholdSubtitle;

  /// No description provided for @morePantry.
  ///
  /// In de, this message translates to:
  /// **'Vorrat'**
  String get morePantry;

  /// No description provided for @morePantrySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Was du schon zu Hause hast'**
  String get morePantrySubtitle;

  /// No description provided for @moreImport.
  ///
  /// In de, this message translates to:
  /// **'Rezept importieren'**
  String get moreImport;

  /// No description provided for @moreImportSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Aus Text, PDF, Weblink, Foto, Produkt oder Rezeptdatei'**
  String get moreImportSubtitle;

  /// No description provided for @moreSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get moreSettings;

  /// No description provided for @moreSettingsSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Design, Sprache und Kochmodus'**
  String get moreSettingsSubtitle;

  /// No description provided for @moreBackup.
  ///
  /// In de, this message translates to:
  /// **'Backup und Wiederherstellung'**
  String get moreBackup;

  /// No description provided for @moreBackupSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Daten sichern, wiederherstellen und Rezepte austauschen'**
  String get moreBackupSubtitle;

  /// No description provided for @moreAbout.
  ///
  /// In de, this message translates to:
  /// **'Über neXart cook'**
  String get moreAbout;

  /// No description provided for @moreAboutSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Version und Lizenzen'**
  String get moreAboutSubtitle;

  /// No description provided for @moreAboutLegalese.
  ///
  /// In de, this message translates to:
  /// **'neXart cook arbeitet offline. Deine Daten bleiben auf diesem Gerät. Nur auf deinen Wunsch geht es online: beim Import von einer Webseite und beim Senden der Einkaufsliste an Bring!.'**
  String get moreAboutLegalese;

  /// No description provided for @homeHeroCommand.
  ///
  /// In de, this message translates to:
  /// **'cat woche.md'**
  String get homeHeroCommand;

  /// No description provided for @homeHeroPlan.
  ///
  /// In de, this message translates to:
  /// **'Planen'**
  String get homeHeroPlan;

  /// No description provided for @homeHeroShop.
  ///
  /// In de, this message translates to:
  /// **'Einkaufen'**
  String get homeHeroShop;

  /// No description provided for @homeStatMeals.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeiten'**
  String get homeStatMeals;

  /// No description provided for @homeStatShopping.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get homeStatShopping;

  /// No description provided for @homeStatPantry.
  ///
  /// In de, this message translates to:
  /// **'Vorrat'**
  String get homeStatPantry;

  /// No description provided for @homeStatOpen.
  ///
  /// In de, this message translates to:
  /// **'{count} offen'**
  String homeStatOpen(int count);

  /// No description provided for @homeSectionPlan.
  ///
  /// In de, this message translates to:
  /// **'Planung'**
  String get homeSectionPlan;

  /// No description provided for @homeThemeToLight.
  ///
  /// In de, this message translates to:
  /// **'Helles Design'**
  String get homeThemeToLight;

  /// No description provided for @homeThemeToDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkles Design'**
  String get homeThemeToDark;

  /// No description provided for @homeSlotsLegend.
  ///
  /// In de, this message translates to:
  /// **'Balken: Frühstück, Mittag, Abendbrot'**
  String get homeSlotsLegend;

  /// No description provided for @homeExpiring.
  ///
  /// In de, this message translates to:
  /// **'Vorrat prüfen: {names}'**
  String homeExpiring(String names);

  /// No description provided for @householdNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Name des Haushalts'**
  String get householdNameLabel;

  /// No description provided for @householdRenameTooltip.
  ///
  /// In de, this message translates to:
  /// **'Haushalt umbenennen'**
  String get householdRenameTooltip;

  /// No description provided for @householdRenameTitle.
  ///
  /// In de, this message translates to:
  /// **'Haushalt umbenennen'**
  String get householdRenameTitle;

  /// No description provided for @householdNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get householdNameRequired;

  /// No description provided for @householdPersonsTitle.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get householdPersonsTitle;

  /// No description provided for @householdAddPerson.
  ///
  /// In de, this message translates to:
  /// **'Person hinzufügen'**
  String get householdAddPerson;

  /// No description provided for @householdEditPerson.
  ///
  /// In de, this message translates to:
  /// **'Person bearbeiten'**
  String get householdEditPerson;

  /// No description provided for @householdEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Lege die Personen an, die mitessen'**
  String get householdEmptyTitle;

  /// No description provided for @householdEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Mit Personen kannst du Mahlzeiten zuordnen, auch verschiedene Rezepte für verschiedene Leute am selben Tisch.'**
  String get householdEmptyMessage;

  /// No description provided for @householdPersonName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get householdPersonName;

  /// No description provided for @householdPersonNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get householdPersonNameRequired;

  /// No description provided for @householdPhotoTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto'**
  String get householdPhotoTitle;

  /// No description provided for @householdPhotoCamera.
  ///
  /// In de, this message translates to:
  /// **'Kamera'**
  String get householdPhotoCamera;

  /// No description provided for @householdPhotoGallery.
  ///
  /// In de, this message translates to:
  /// **'Galerie'**
  String get householdPhotoGallery;

  /// No description provided for @householdPhotoRemove.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get householdPhotoRemove;

  /// No description provided for @householdDietsTitle.
  ///
  /// In de, this message translates to:
  /// **'Ernährungsform'**
  String get householdDietsTitle;

  /// No description provided for @householdDietsHelp.
  ///
  /// In de, this message translates to:
  /// **'Mehrfachauswahl möglich.'**
  String get householdDietsHelp;

  /// No description provided for @householdRestrictionsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einschränkungen'**
  String get householdRestrictionsTitle;

  /// No description provided for @householdRestrictionsHelp.
  ///
  /// In de, this message translates to:
  /// **'Zum Beispiel Allergien oder Zutaten, die jemand nicht isst.'**
  String get householdRestrictionsHelp;

  /// No description provided for @householdRestrictionsHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Erdnüsse'**
  String get householdRestrictionsHint;

  /// No description provided for @householdRestrictionAdd.
  ///
  /// In de, this message translates to:
  /// **'Einschränkung hinzufügen'**
  String get householdRestrictionAdd;

  /// No description provided for @householdTagsTitle.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get householdTagsTitle;

  /// No description provided for @householdTagsHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Eltern'**
  String get householdTagsHint;

  /// No description provided for @householdTagAdd.
  ///
  /// In de, this message translates to:
  /// **'Tag hinzufügen'**
  String get householdTagAdd;

  /// No description provided for @householdChipRemove.
  ///
  /// In de, this message translates to:
  /// **'„{label}“ entfernen'**
  String householdChipRemove(String label);

  /// No description provided for @householdActiveTitle.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get householdActiveTitle;

  /// No description provided for @householdActiveHelp.
  ///
  /// In de, this message translates to:
  /// **'Aktive Personen werden bei neuen Mahlzeiten automatisch vorausgewählt.'**
  String get householdActiveHelp;

  /// No description provided for @householdStatusActive.
  ///
  /// In de, this message translates to:
  /// **'Aktiv'**
  String get householdStatusActive;

  /// No description provided for @householdStatusInactive.
  ///
  /// In de, this message translates to:
  /// **'Inaktiv'**
  String get householdStatusInactive;

  /// No description provided for @householdActiveSwitchLabel.
  ///
  /// In de, this message translates to:
  /// **'{name} aktiv'**
  String householdActiveSwitchLabel(String name);

  /// No description provided for @householdPersonSemantics.
  ///
  /// In de, this message translates to:
  /// **'{name}, {status}'**
  String householdPersonSemantics(String name, String status);

  /// No description provided for @householdPersonEditHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um die Person zu bearbeiten'**
  String get householdPersonEditHint;

  /// No description provided for @householdNoDetails.
  ///
  /// In de, this message translates to:
  /// **'Keine Angaben'**
  String get householdNoDetails;

  /// No description provided for @householdDeletePerson.
  ///
  /// In de, this message translates to:
  /// **'Person löschen'**
  String get householdDeletePerson;

  /// No description provided for @householdDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen?'**
  String householdDeleteTitle(String name);

  /// No description provided for @householdDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'{name} wird auch aus allen geplanten Mahlzeiten entfernt. Die Mahlzeiten und Rezepte selbst bleiben erhalten.'**
  String householdDeleteMessage(String name);

  /// No description provided for @householdDeletedSnack.
  ///
  /// In de, this message translates to:
  /// **'{name} wurde gelöscht.'**
  String householdDeletedSnack(String name);

  /// No description provided for @householdSaveFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Person konnte nicht gespeichert werden.'**
  String get householdSaveFailed;

  /// No description provided for @importTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept hinzufügen'**
  String get importTitle;

  /// No description provided for @importHubIntro.
  ///
  /// In de, this message translates to:
  /// **'Wie möchtest du dein Rezept erfassen? Egal welchen Weg du wählst: Du prüfst und bearbeitest das Ergebnis, bevor etwas gespeichert wird.'**
  String get importHubIntro;

  /// No description provided for @importTextTitle.
  ///
  /// In de, this message translates to:
  /// **'Text einfügen'**
  String get importTextTitle;

  /// No description provided for @importTextSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Rezepttext eintippen oder aus der Zwischenablage einfügen.'**
  String get importTextSubtitle;

  /// No description provided for @importPdfTitle.
  ///
  /// In de, this message translates to:
  /// **'PDF-Datei'**
  String get importPdfTitle;

  /// No description provided for @importPdfSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept aus einer PDF-Datei mit Text lesen.'**
  String get importPdfSubtitle;

  /// No description provided for @importWebTitle.
  ///
  /// In de, this message translates to:
  /// **'Weblink'**
  String get importWebTitle;

  /// No description provided for @importWebSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Rezeptseite aus dem Internet laden. Dieser Weg braucht eine Verbindung.'**
  String get importWebSubtitle;

  /// No description provided for @importPhotoTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto'**
  String get importPhotoTitle;

  /// No description provided for @importPhotoSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept abfotografieren oder ein Bild aus der Galerie wählen.'**
  String get importPhotoSubtitle;

  /// No description provided for @importPhotoUnavailableShort.
  ///
  /// In de, this message translates to:
  /// **'Nicht verfügbar: Auf diesem Gerät steht keine Texterkennung bereit. Nutze Text, PDF oder die manuelle Eingabe.'**
  String get importPhotoUnavailableShort;

  /// No description provided for @importManualTitle.
  ///
  /// In de, this message translates to:
  /// **'Lieber selbst eintippen?'**
  String get importManualTitle;

  /// No description provided for @importManualMessage.
  ///
  /// In de, this message translates to:
  /// **'Du kannst jedes Rezept auch manuell erfassen.'**
  String get importManualMessage;

  /// No description provided for @importManualButton.
  ///
  /// In de, this message translates to:
  /// **'Rezept manuell erfassen'**
  String get importManualButton;

  /// No description provided for @importAsText.
  ///
  /// In de, this message translates to:
  /// **'Als Text einfügen'**
  String get importAsText;

  /// No description provided for @importCancelled.
  ///
  /// In de, this message translates to:
  /// **'Import abgebrochen.'**
  String get importCancelled;

  /// No description provided for @importProgressNote.
  ///
  /// In de, this message translates to:
  /// **'Das kann einen Moment dauern. Du kannst jederzeit abbrechen.'**
  String get importProgressNote;

  /// No description provided for @importProgressText.
  ///
  /// In de, this message translates to:
  /// **'Text wird gelesen …'**
  String get importProgressText;

  /// No description provided for @importProgressPdf.
  ///
  /// In de, this message translates to:
  /// **'PDF wird gelesen …'**
  String get importProgressPdf;

  /// No description provided for @importProgressWeb.
  ///
  /// In de, this message translates to:
  /// **'Webseite wird geladen …'**
  String get importProgressWeb;

  /// No description provided for @importProgressPhoto.
  ///
  /// In de, this message translates to:
  /// **'Text im Foto wird erkannt …'**
  String get importProgressPhoto;

  /// No description provided for @importNothingFound.
  ///
  /// In de, this message translates to:
  /// **'Es wurde kein Rezept erkannt. Prüfe die Quelle oder erfasse das Rezept manuell.'**
  String get importNothingFound;

  /// No description provided for @importTextScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'Text einfügen'**
  String get importTextScreenTitle;

  /// No description provided for @importTextIntro.
  ///
  /// In de, this message translates to:
  /// **'Füge den Text eines Rezepts ein, zum Beispiel aus einer Nachricht, einer Notiz oder von einer Webseite. Name, Zutaten, Mengen, Schritte und Zeiten werden automatisch erkannt. Du prüfst alles, bevor es gespeichert wird.'**
  String get importTextIntro;

  /// No description provided for @importTextFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Rezepttext'**
  String get importTextFieldLabel;

  /// No description provided for @importTextFieldHint.
  ///
  /// In de, this message translates to:
  /// **'Rezept hier einfügen oder eintippen …'**
  String get importTextFieldHint;

  /// No description provided for @importPasteClipboard.
  ///
  /// In de, this message translates to:
  /// **'Aus Zwischenablage einfügen'**
  String get importPasteClipboard;

  /// No description provided for @importClipboardEmpty.
  ///
  /// In de, this message translates to:
  /// **'Die Zwischenablage enthält keinen Text.'**
  String get importClipboardEmpty;

  /// No description provided for @importTextAnalyze.
  ///
  /// In de, this message translates to:
  /// **'Rezept erkennen'**
  String get importTextAnalyze;

  /// No description provided for @importSourceLine.
  ///
  /// In de, this message translates to:
  /// **'Quelle: {source}'**
  String importSourceLine(String source);

  /// No description provided for @importFormatTitle.
  ///
  /// In de, this message translates to:
  /// **'So erkennt die App dein Rezept'**
  String get importFormatTitle;

  /// No description provided for @importFormatBody.
  ///
  /// In de, this message translates to:
  /// **'Die erste Zeile ist der Rezeptname. Zutaten stehen zeilenweise unter „Zutaten“, die Schritte unter „Zubereitung“. Auch kopierter Webseiten-Text mit HTML wird erkannt.'**
  String get importFormatBody;

  /// No description provided for @importFormatExample.
  ///
  /// In de, this message translates to:
  /// **'Spaghetti Carbonara\nPortionen: 2\n\nZutaten\n200 g Spaghetti\n100 g Speck\n2 Eier\n\nZubereitung\n1. Spaghetti 10 Minuten kochen.\n2. Speck anbraten.\n3. Alles mit den Eiern vermengen.'**
  String get importFormatExample;

  /// No description provided for @importFormatUseExample.
  ///
  /// In de, this message translates to:
  /// **'Beispiel einsetzen'**
  String get importFormatUseExample;

  /// No description provided for @importPdfScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'PDF importieren'**
  String get importPdfScreenTitle;

  /// No description provided for @importPdfIntro.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine PDF-Datei mit einem Rezept. Der Text im PDF wird direkt auf deinem Gerät gelesen. Du prüfst das Ergebnis, bevor es gespeichert wird.'**
  String get importPdfIntro;

  /// No description provided for @importPdfPick.
  ///
  /// In de, this message translates to:
  /// **'PDF-Datei wählen'**
  String get importPdfPick;

  /// No description provided for @importPdfScanHint.
  ///
  /// In de, this message translates to:
  /// **'Gescannte PDFs bestehen oft nur aus Bildern und enthalten keinen Text. Dafür eignet sich der Foto-Import.'**
  String get importPdfScanHint;

  /// No description provided for @importPdfToPhoto.
  ///
  /// In de, this message translates to:
  /// **'Stattdessen Foto-Import'**
  String get importPdfToPhoto;

  /// No description provided for @importWebScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'Weblink importieren'**
  String get importWebScreenTitle;

  /// No description provided for @importWebIntro.
  ///
  /// In de, this message translates to:
  /// **'Gib die Adresse einer Rezeptseite ein. Die Seite wird nur auf deinen Wunsch aus dem Internet geladen. Du prüfst das Ergebnis, bevor es gespeichert wird.'**
  String get importWebIntro;

  /// No description provided for @importWebFieldLabel.
  ///
  /// In de, this message translates to:
  /// **'Webadresse'**
  String get importWebFieldLabel;

  /// No description provided for @importWebFieldHint.
  ///
  /// In de, this message translates to:
  /// **'https://www.beispiel.de/rezept'**
  String get importWebFieldHint;

  /// No description provided for @importWebLoad.
  ///
  /// In de, this message translates to:
  /// **'Rezept laden'**
  String get importWebLoad;

  /// No description provided for @importWebOfflineNote.
  ///
  /// In de, this message translates to:
  /// **'Dieser Weg braucht Internet. Es wird nur die Anfrage an die Webseite gesendet, es gibt keinen eigenen Server. Ohne Verbindung kopierst du den Text der Seite und fügst ihn als Text ein.'**
  String get importWebOfflineNote;

  /// No description provided for @importConsentTitle.
  ///
  /// In de, this message translates to:
  /// **'Webseite aus dem Internet laden?'**
  String get importConsentTitle;

  /// No description provided for @importConsentMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Seite {host} wird aus dem Internet geladen. Dabei wird nur die Anfrage an die Webseite gesendet. Aus der App werden keine Daten übertragen.'**
  String importConsentMessage(String host);

  /// No description provided for @importConsentRemember.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr fragen'**
  String get importConsentRemember;

  /// No description provided for @importConsentConfirm.
  ///
  /// In de, this message translates to:
  /// **'Seite laden'**
  String get importConsentConfirm;

  /// No description provided for @importPhotoScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto importieren'**
  String get importPhotoScreenTitle;

  /// No description provided for @importPhotoIntro.
  ///
  /// In de, this message translates to:
  /// **'Fotografiere ein Rezept aus einem Kochbuch oder einer Zeitschrift, oder wähle ein Bild aus der Galerie. Du prüfst das erkannte Rezept, bevor es gespeichert wird.'**
  String get importPhotoIntro;

  /// No description provided for @importPhotoPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Die Texterkennung läuft vollständig auf deinem Gerät. Das Foto wird nirgendwohin gesendet und nicht als Rezeptbild gespeichert.'**
  String get importPhotoPrivacy;

  /// No description provided for @importPhotoCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get importPhotoCamera;

  /// No description provided for @importPhotoGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus Galerie wählen'**
  String get importPhotoGallery;

  /// No description provided for @importPhotoTipsTitle.
  ///
  /// In de, this message translates to:
  /// **'Tipps für ein gutes Ergebnis'**
  String get importPhotoTipsTitle;

  /// No description provided for @importPhotoTip1.
  ///
  /// In de, this message translates to:
  /// **'Gute Beleuchtung ohne Schatten und Spiegelungen.'**
  String get importPhotoTip1;

  /// No description provided for @importPhotoTip2.
  ///
  /// In de, this message translates to:
  /// **'Die Seite gerade und flach halten.'**
  String get importPhotoTip2;

  /// No description provided for @importPhotoTip3.
  ///
  /// In de, this message translates to:
  /// **'Nah genug herangehen, sodass der Text das Bild füllt.'**
  String get importPhotoTip3;

  /// No description provided for @importPhotoTip4.
  ///
  /// In de, this message translates to:
  /// **'Ein Rezept pro Foto.'**
  String get importPhotoTip4;

  /// No description provided for @importPhotoErrorTip.
  ///
  /// In de, this message translates to:
  /// **'Tipp: Mache ein schärferes Foto bei guter Beleuchtung und halte die Seite gerade.'**
  String get importPhotoErrorTip;

  /// No description provided for @importPhotoUnavailableBody.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät steht keine Texterkennung bereit. Du kannst das Rezept stattdessen als Text einfügen oder manuell erfassen.'**
  String get importPhotoUnavailableBody;

  /// No description provided for @importFileTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezeptdatei'**
  String get importFileTitle;

  /// No description provided for @importFileSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Rezepte oder eine geteilte Woche aus einer neXart-cook-Datei übernehmen.'**
  String get importFileSubtitle;

  /// No description provided for @incomingFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ließ sich nicht öffnen.'**
  String get incomingFailed;

  /// No description provided for @incomingIsBackup.
  ///
  /// In de, this message translates to:
  /// **'Das ist eine Sicherung. Stelle sie unter „Mehr“ › „Backup und Wiederherstellung“ wieder her.'**
  String get incomingIsBackup;

  /// No description provided for @onlineSearchTitle.
  ///
  /// In de, this message translates to:
  /// **'Produkt online suchen'**
  String get onlineSearchTitle;

  /// No description provided for @onlineSearchLabel.
  ///
  /// In de, this message translates to:
  /// **'Produktname'**
  String get onlineSearchLabel;

  /// No description provided for @onlineSearchHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. La Mia Familia Vier Käse'**
  String get onlineSearchHint;

  /// No description provided for @onlineSearchRun.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get onlineSearchRun;

  /// No description provided for @onlineSearchPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Gesucht wird bei Open Food Facts, einer offenen Datenbank, ohne Anmeldung. Gesendet werden nur deine Suchwörter.'**
  String get onlineSearchPrivacy;

  /// No description provided for @onlineSearching.
  ///
  /// In de, this message translates to:
  /// **'Produkte werden gesucht …'**
  String get onlineSearching;

  /// No description provided for @onlineSearchNothing.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden. Versuche andere oder weniger Wörter, oder lies den Strichcode der Packung ein.'**
  String get onlineSearchNothing;

  /// No description provided for @onlineSearchAttribution.
  ///
  /// In de, this message translates to:
  /// **'Daten: Open Food Facts (offene Datenbank, ODbL). Produktfotos: CC BY-SA.'**
  String get onlineSearchAttribution;

  /// No description provided for @onlinePackCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Stück je Packung'**
  String onlinePackCount(int count);

  /// No description provided for @onlineLoadingDetails.
  ///
  /// In de, this message translates to:
  /// **'Details werden geladen …'**
  String get onlineLoadingDetails;

  /// No description provided for @onlineConsentTitle.
  ///
  /// In de, this message translates to:
  /// **'Online suchen?'**
  String get onlineConsentTitle;

  /// No description provided for @onlineConsentMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine Suchwörter werden an Open Food Facts bzw. Wikimedia Commons gesendet, beide offen und ohne Anmeldung. Fotos werden von dort geladen. Sonst wird nichts übertragen.'**
  String get onlineConsentMessage;

  /// No description provided for @onlineConsentConfirm.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get onlineConsentConfirm;

  /// No description provided for @onlineHubTitle.
  ///
  /// In de, this message translates to:
  /// **'Produkt online suchen'**
  String get onlineHubTitle;

  /// No description provided for @onlineHubSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Nach dem Namen suchen, mit Foto und Packungsinhalt aus einer offenen Datenbank.'**
  String get onlineHubSubtitle;

  /// No description provided for @onlineProductCardTitle.
  ///
  /// In de, this message translates to:
  /// **'Nach Namen suchen'**
  String get onlineProductCardTitle;

  /// No description provided for @onlineProductCardText.
  ///
  /// In de, this message translates to:
  /// **'Findet Name, Foto und Packungsinhalt bei Open Food Facts, ohne Anmeldung.'**
  String get onlineProductCardText;

  /// No description provided for @onlineProductCardButton.
  ///
  /// In de, this message translates to:
  /// **'Online suchen'**
  String get onlineProductCardButton;

  /// No description provided for @onlineProductPhotoLoading.
  ///
  /// In de, this message translates to:
  /// **'Produktfoto wird geladen …'**
  String get onlineProductPhotoLoading;

  /// No description provided for @onlineProductPhotoFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Produktfoto konnte nicht geladen werden. Das Rezept entsteht ohne Foto.'**
  String get onlineProductPhotoFailed;

  /// No description provided for @onlinePhotoTitle.
  ///
  /// In de, this message translates to:
  /// **'Foto online suchen'**
  String get onlinePhotoTitle;

  /// No description provided for @onlinePhotoLabel.
  ///
  /// In de, this message translates to:
  /// **'Wonach suchen?'**
  String get onlinePhotoLabel;

  /// No description provided for @onlinePhotoHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Pizza Vier Käse'**
  String get onlinePhotoHint;

  /// No description provided for @onlinePhotoPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Gesucht wird bei Open Food Facts (Produktfotos) und Wikimedia Commons (freie Fotos), ohne Anmeldung. Gesendet werden nur deine Suchwörter.'**
  String get onlinePhotoPrivacy;

  /// No description provided for @onlinePhotoSearching.
  ///
  /// In de, this message translates to:
  /// **'Fotos werden gesucht …'**
  String get onlinePhotoSearching;

  /// No description provided for @onlinePhotoSectionProducts.
  ///
  /// In de, this message translates to:
  /// **'Produktfotos · Open Food Facts'**
  String get onlinePhotoSectionProducts;

  /// No description provided for @onlinePhotoSectionCommons.
  ///
  /// In de, this message translates to:
  /// **'Freie Fotos · Wikimedia Commons'**
  String get onlinePhotoSectionCommons;

  /// No description provided for @onlinePhotoNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Fotos gefunden.'**
  String get onlinePhotoNone;

  /// No description provided for @onlinePhotoOpen.
  ///
  /// In de, this message translates to:
  /// **'Foto ansehen: {title}'**
  String onlinePhotoOpen(String title);

  /// No description provided for @onlinePhotoUse.
  ///
  /// In de, this message translates to:
  /// **'Foto übernehmen'**
  String get onlinePhotoUse;

  /// No description provided for @onlinePhotoDownloading.
  ///
  /// In de, this message translates to:
  /// **'Foto wird geladen …'**
  String get onlinePhotoDownloading;

  /// No description provided for @onlinePhotoCredit.
  ///
  /// In de, this message translates to:
  /// **'Foto: {credit}'**
  String onlinePhotoCredit(String credit);

  /// No description provided for @onlineEditorPhotoButton.
  ///
  /// In de, this message translates to:
  /// **'Online suchen'**
  String get onlineEditorPhotoButton;

  /// No description provided for @onlineAddIngredient.
  ///
  /// In de, this message translates to:
  /// **'Online suchen'**
  String get onlineAddIngredient;

  /// No description provided for @onlineIngredientAdded.
  ///
  /// In de, this message translates to:
  /// **'{name} wurde als Zutat hinzugefügt.'**
  String onlineIngredientAdded(String name);

  /// No description provided for @onlineItemSearch.
  ///
  /// In de, this message translates to:
  /// **'Produkt online suchen'**
  String get onlineItemSearch;

  /// No description provided for @onlineErrorPhotoOffline.
  ///
  /// In de, this message translates to:
  /// **'Das Foto konnte nicht geladen werden. Prüfe dein Netz.'**
  String get onlineErrorPhotoOffline;

  /// No description provided for @onlineErrorPhoto.
  ///
  /// In de, this message translates to:
  /// **'Das Foto konnte nicht geladen werden.'**
  String get onlineErrorPhoto;

  /// No description provided for @onlineErrorCommonsOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zu Wikimedia Commons. Prüfe dein Netz.'**
  String get onlineErrorCommonsOffline;

  /// No description provided for @onlineErrorCommonsTimeout.
  ///
  /// In de, this message translates to:
  /// **'Wikimedia Commons hat nicht rechtzeitig geantwortet. Versuche es noch einmal.'**
  String get onlineErrorCommonsTimeout;

  /// No description provided for @onlineErrorCommonsSecure.
  ///
  /// In de, this message translates to:
  /// **'Die sichere Verbindung zu Wikimedia Commons ist fehlgeschlagen. Prüfe Datum und Uhrzeit deines Geräts und das Netzwerk.'**
  String get onlineErrorCommonsSecure;

  /// No description provided for @onlineErrorCommonsBusy.
  ///
  /// In de, this message translates to:
  /// **'Wikimedia Commons ist gerade überlastet. Versuche es in einer Minute noch einmal.'**
  String get onlineErrorCommonsBusy;

  /// No description provided for @onlineErrorCommons.
  ///
  /// In de, this message translates to:
  /// **'Wikimedia Commons hat unerwartet geantwortet. Versuche es später noch einmal.'**
  String get onlineErrorCommons;

  /// No description provided for @planWeekLabel.
  ///
  /// In de, this message translates to:
  /// **'KW {week} · {range}'**
  String planWeekLabel(int week, String range);

  /// No description provided for @planWeekRangeSameMonth.
  ///
  /// In de, this message translates to:
  /// **'{start}–{end}'**
  String planWeekRangeSameMonth(String start, String end);

  /// No description provided for @planWeekRangeSameYear.
  ///
  /// In de, this message translates to:
  /// **'{start}–{end}'**
  String planWeekRangeSameYear(String start, String end);

  /// No description provided for @planWeekRangeCrossYear.
  ///
  /// In de, this message translates to:
  /// **'{start}–{end}'**
  String planWeekRangeCrossYear(String start, String end);

  /// Datumsmuster (intl) für den Wochenbereich im Kopf
  ///
  /// In de, this message translates to:
  /// **'d.'**
  String get planPatternRangeSameMonthStart;

  /// Datumsmuster (intl) für den Wochenbereich im Kopf
  ///
  /// In de, this message translates to:
  /// **'d. MMM y'**
  String get planPatternRangeSameMonthEnd;

  /// Datumsmuster (intl) für den Wochenbereich im Kopf
  ///
  /// In de, this message translates to:
  /// **'d. MMM'**
  String get planPatternRangeSameYearStart;

  /// Datumsmuster (intl) für den Wochenbereich im Kopf
  ///
  /// In de, this message translates to:
  /// **'d. MMM y'**
  String get planPatternRangeSameYearEnd;

  /// Datumsmuster (intl) für den Wochenbereich im Kopf
  ///
  /// In de, this message translates to:
  /// **'d. MMM y'**
  String get planPatternRangeCrossYearStart;

  /// Datumsmuster (intl) für den Wochenbereich im Kopf
  ///
  /// In de, this message translates to:
  /// **'d. MMM y'**
  String get planPatternRangeCrossYearEnd;

  /// Datumsmuster (intl) für Wochentag mit Datum, z. B. Montag 5. Oktober
  ///
  /// In de, this message translates to:
  /// **'EEEE d. MMMM'**
  String get planPatternDayLong;

  /// Datumsmuster (intl) für kurzes Datum, z. B. 5. Okt.
  ///
  /// In de, this message translates to:
  /// **'d. MMM'**
  String get planPatternDayShort;

  /// Datumsmuster (intl) für Tagesauswahl, z. B. Mo. 5
  ///
  /// In de, this message translates to:
  /// **'EEE d'**
  String get planPatternDayChip;

  /// No description provided for @planRelativeThisWeek.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle Woche'**
  String get planRelativeThisWeek;

  /// No description provided for @planRelativeNextWeek.
  ///
  /// In de, this message translates to:
  /// **'Nächste Woche'**
  String get planRelativeNextWeek;

  /// No description provided for @planRelativePreviousWeek.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Woche'**
  String get planRelativePreviousWeek;

  /// No description provided for @planRelativeInWeeks.
  ///
  /// In de, this message translates to:
  /// **'In {count} Wochen'**
  String planRelativeInWeeks(int count);

  /// No description provided for @planRelativeWeeksAgo.
  ///
  /// In de, this message translates to:
  /// **'Vor {count} Wochen'**
  String planRelativeWeeksAgo(int count);

  /// No description provided for @planPreviousWeekTooltip.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Woche'**
  String get planPreviousWeekTooltip;

  /// No description provided for @planNextWeekTooltip.
  ///
  /// In de, this message translates to:
  /// **'Nächste Woche'**
  String get planNextWeekTooltip;

  /// No description provided for @planPickWeekHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um eine andere Woche zu wählen'**
  String get planPickWeekHint;

  /// No description provided for @planGoToCurrentWeek.
  ///
  /// In de, this message translates to:
  /// **'Zur aktuellen Woche'**
  String get planGoToCurrentWeek;

  /// No description provided for @planNotCurrentHint.
  ///
  /// In de, this message translates to:
  /// **'Du siehst nicht die aktuelle Woche ({relative}).'**
  String planNotCurrentHint(String relative);

  /// No description provided for @planSummary.
  ///
  /// In de, this message translates to:
  /// **'{planned} von {total} Mahlzeiten geplant'**
  String planSummary(int planned, int total);

  /// No description provided for @planEmptyPlanTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Wochenplan ist noch leer'**
  String get planEmptyPlanTitle;

  /// No description provided for @planEmptyPlanMessage.
  ///
  /// In de, this message translates to:
  /// **'Tippe bei einem Tag auf „hinzufügen“ und wähle ein Rezept. Du musst nicht jede Mahlzeit planen, auch eine unvollständige Woche ist völlig in Ordnung.'**
  String get planEmptyPlanMessage;

  /// No description provided for @planEmptyWeekTitle.
  ///
  /// In de, this message translates to:
  /// **'In dieser Woche ist noch nichts geplant'**
  String get planEmptyWeekTitle;

  /// No description provided for @planEmptyWeekMessage.
  ///
  /// In de, this message translates to:
  /// **'Tippe bei einem Tag auf „hinzufügen“. Über das Menü oben kannst du auch eine fertig geplante Woche in die nächste kopieren.'**
  String get planEmptyWeekMessage;

  /// No description provided for @planSlotAdd.
  ///
  /// In de, this message translates to:
  /// **'hinzufügen'**
  String get planSlotAdd;

  /// No description provided for @planSlotEmptySemantics.
  ///
  /// In de, this message translates to:
  /// **'{day}, {slot}: noch nichts geplant'**
  String planSlotEmptySemantics(String day, String slot);

  /// No description provided for @planSlotEmptyHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um ein Rezept hinzuzufügen'**
  String get planSlotEmptyHint;

  /// No description provided for @planSlotAddAnotherTooltip.
  ///
  /// In de, this message translates to:
  /// **'Weiteres Rezept für {slot} hinzufügen'**
  String planSlotAddAnotherTooltip(String slot);

  /// No description provided for @planEntrySemantics.
  ///
  /// In de, this message translates to:
  /// **'{day}, {slot}: {recipe}, {quantity}'**
  String planEntrySemantics(
    String day,
    String slot,
    String recipe,
    String quantity,
  );

  /// No description provided for @planEntryForPersons.
  ///
  /// In de, this message translates to:
  /// **'für {names}'**
  String planEntryForPersons(String names);

  /// No description provided for @planNamesJoin.
  ///
  /// In de, this message translates to:
  /// **'{others} und {last}'**
  String planNamesJoin(String others, String last);

  /// No description provided for @planEntryEditHint.
  ///
  /// In de, this message translates to:
  /// **'Tippen, um die Mahlzeit zu bearbeiten'**
  String get planEntryEditHint;

  /// No description provided for @planHintFromStock.
  ///
  /// In de, this message translates to:
  /// **'aus Vorrat'**
  String get planHintFromStock;

  /// No description provided for @planHintBuy.
  ///
  /// In de, this message translates to:
  /// **'neu einkaufen'**
  String get planHintBuy;

  /// No description provided for @planHintPartial.
  ///
  /// In de, this message translates to:
  /// **'teils aus Vorrat'**
  String get planHintPartial;

  /// No description provided for @planRecipeMissing.
  ///
  /// In de, this message translates to:
  /// **'Rezept nicht mehr vorhanden'**
  String get planRecipeMissing;

  /// No description provided for @planDropHere.
  ///
  /// In de, this message translates to:
  /// **'Hier ablegen'**
  String get planDropHere;

  /// No description provided for @planActionMove.
  ///
  /// In de, this message translates to:
  /// **'Verschieben'**
  String get planActionMove;

  /// No description provided for @planEntryRemoveTooltip.
  ///
  /// In de, this message translates to:
  /// **'Rezept aus der Mahlzeit entfernen'**
  String get planEntryRemoveTooltip;

  /// No description provided for @planEntryRemovedSnack.
  ///
  /// In de, this message translates to:
  /// **'„{recipe}“ entfernt.'**
  String planEntryRemovedSnack(String recipe);

  /// No description provided for @planEntryAddedSnack.
  ///
  /// In de, this message translates to:
  /// **'„{recipe}“ geplant: {day}, {slot}.'**
  String planEntryAddedSnack(String recipe, String day, String slot);

  /// No description provided for @planEntryMovedSnack.
  ///
  /// In de, this message translates to:
  /// **'Verschoben nach {day}, {slot}.'**
  String planEntryMovedSnack(String day, String slot);

  /// No description provided for @planMenuCopyWeek.
  ///
  /// In de, this message translates to:
  /// **'Woche in nächste Woche kopieren'**
  String get planMenuCopyWeek;

  /// No description provided for @planCopyNothing.
  ///
  /// In de, this message translates to:
  /// **'In dieser Woche ist nichts geplant, das sich kopieren ließe.'**
  String get planCopyNothing;

  /// No description provided for @planCopyConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Woche kopieren?'**
  String get planCopyConfirmTitle;

  /// No description provided for @planCopyConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag} other{{count} Einträge}} aus {range} werden in die nächste Woche ({nextRange}) kopiert. Was dort schon geplant ist, bleibt erhalten; die kopierten Rezepte kommen dazu.'**
  String planCopyConfirmMessage(int count, String range, String nextRange);

  /// No description provided for @planCopiedSnack.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag} other{{count} Einträge}} in die nächste Woche kopiert.'**
  String planCopiedSnack(int count);

  /// No description provided for @planCopiedShow.
  ///
  /// In de, this message translates to:
  /// **'Ansehen'**
  String get planCopiedShow;

  /// No description provided for @planEditorTitle.
  ///
  /// In de, this message translates to:
  /// **'{slot} · {day}'**
  String planEditorTitle(String slot, String day);

  /// No description provided for @planEditorEmpty.
  ///
  /// In de, this message translates to:
  /// **'In dieser Mahlzeit ist nichts mehr geplant.'**
  String get planEditorEmpty;

  /// No description provided for @planEditorAddRecipe.
  ///
  /// In de, this message translates to:
  /// **'Weiteres Rezept hinzufügen'**
  String get planEditorAddRecipe;

  /// No description provided for @planEditorPickRecipeTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept für {slot} wählen'**
  String planEditorPickRecipeTitle(String slot);

  /// No description provided for @planEditorClear.
  ///
  /// In de, this message translates to:
  /// **'Ganze Mahlzeit leeren'**
  String get planEditorClear;

  /// No description provided for @planClearTitle.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit leeren?'**
  String get planClearTitle;

  /// No description provided for @planClearMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Das Rezept wird} other{Alle {count} Rezepte werden}} aus {slot} am {day} entfernt.'**
  String planClearMessage(int count, String slot, String day);

  /// No description provided for @planClearedSnack.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit geleert.'**
  String get planClearedSnack;

  /// No description provided for @planQuantityLabel.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get planQuantityLabel;

  /// No description provided for @planQuantityInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine Menge größer als 0 ein.'**
  String get planQuantityInvalid;

  /// No description provided for @planQuantityDecrease.
  ///
  /// In de, this message translates to:
  /// **'Menge verringern'**
  String get planQuantityDecrease;

  /// No description provided for @planQuantityIncrease.
  ///
  /// In de, this message translates to:
  /// **'Menge erhöhen'**
  String get planQuantityIncrease;

  /// No description provided for @planPersonsLabel.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get planPersonsLabel;

  /// No description provided for @planPersonsHelp.
  ///
  /// In de, this message translates to:
  /// **'Wer isst dieses Rezept mit?'**
  String get planPersonsHelp;

  /// No description provided for @planPersonsNoneInHousehold.
  ///
  /// In de, this message translates to:
  /// **'Im Haushalt sind noch keine Personen angelegt. Du findest sie unter „Haushalt“.'**
  String get planPersonsNoneInHousehold;

  /// No description provided for @planPersonInactive.
  ///
  /// In de, this message translates to:
  /// **'{name} (inaktiv)'**
  String planPersonInactive(String name);

  /// No description provided for @planMoveTitle.
  ///
  /// In de, this message translates to:
  /// **'Verschieben nach'**
  String get planMoveTitle;

  /// No description provided for @planMoveConfirm.
  ///
  /// In de, this message translates to:
  /// **'Verschieben'**
  String get planMoveConfirm;

  /// No description provided for @planDayLabel.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get planDayLabel;

  /// No description provided for @planSlotLabel.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit'**
  String get planSlotLabel;

  /// No description provided for @planOtherDate.
  ///
  /// In de, this message translates to:
  /// **'Anderes Datum …'**
  String get planOtherDate;

  /// No description provided for @planDatePickerHelp.
  ///
  /// In de, this message translates to:
  /// **'Datum wählen'**
  String get planDatePickerHelp;

  /// No description provided for @planAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Zum Wochenplan hinzufügen'**
  String get planAddTitle;

  /// No description provided for @planAddExisting.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{In dieser Mahlzeit ist schon 1 Rezept geplant. Das neue kommt dazu.} other{In dieser Mahlzeit sind schon {count} Rezepte geplant. Das neue kommt dazu.}}'**
  String planAddExisting(int count);

  /// No description provided for @planAddConfirm.
  ///
  /// In de, this message translates to:
  /// **'Zum Plan hinzufügen'**
  String get planAddConfirm;

  /// No description provided for @planWeekPickerTitle.
  ///
  /// In de, this message translates to:
  /// **'Woche wählen'**
  String get planWeekPickerTitle;

  /// No description provided for @planWeekPickerCalendar.
  ///
  /// In de, this message translates to:
  /// **'Datum im Kalender wählen'**
  String get planWeekPickerCalendar;

  /// No description provided for @planWeekPickerSummary.
  ///
  /// In de, this message translates to:
  /// **'{planned} von {total} geplant'**
  String planWeekPickerSummary(int planned, int total);

  /// No description provided for @planQuantitySheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Wie viel einplanen?'**
  String get planQuantitySheetTitle;

  /// No description provided for @planQuantityBatch.
  ///
  /// In de, this message translates to:
  /// **'Ein Ansatz ergibt {quantity}.'**
  String planQuantityBatch(String quantity);

  /// No description provided for @planChoiceHousehold.
  ///
  /// In de, this message translates to:
  /// **'{quantity} · Haushalt'**
  String planChoiceHousehold(String quantity);

  /// No description provided for @planChoiceBatch.
  ///
  /// In de, this message translates to:
  /// **'{quantity} · 1 Ansatz'**
  String planChoiceBatch(String quantity);

  /// No description provided for @planChoiceBatches.
  ///
  /// In de, this message translates to:
  /// **'{quantity} · {count} Ansätze'**
  String planChoiceBatches(String quantity, int count);

  /// No description provided for @planQuantityConfirm.
  ///
  /// In de, this message translates to:
  /// **'Einplanen'**
  String get planQuantityConfirm;

  /// No description provided for @planPickerSuggestion.
  ///
  /// In de, this message translates to:
  /// **'Vorschlag: {quantity}'**
  String planPickerSuggestion(String quantity);

  /// No description provided for @planSuggestButton.
  ///
  /// In de, this message translates to:
  /// **'Woche vorschlagen'**
  String get planSuggestButton;

  /// No description provided for @planSuggestTitle.
  ///
  /// In de, this message translates to:
  /// **'Wochenvorschlag'**
  String get planSuggestTitle;

  /// No description provided for @planSuggestIntro.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge für die freien Mahlzeiten, passend zu Personen, Vorrat und Abwechslung. Geplant wird erst, wenn du übernimmst.'**
  String get planSuggestIntro;

  /// No description provided for @planSuggestMeals.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeiten'**
  String get planSuggestMeals;

  /// No description provided for @planSuggestPersons.
  ///
  /// In de, this message translates to:
  /// **'Wer isst mit?'**
  String get planSuggestPersons;

  /// No description provided for @planSuggestPastWeek.
  ///
  /// In de, this message translates to:
  /// **'Diese Woche ist vorbei. Wechsle im Plan zu einer aktuellen Woche.'**
  String get planSuggestPastWeek;

  /// No description provided for @planSuggestNoFreeSlot.
  ///
  /// In de, this message translates to:
  /// **'Für die gewählten Mahlzeiten ist in dieser Woche nichts mehr frei.'**
  String get planSuggestNoFreeSlot;

  /// No description provided for @planSuggestNoRecipe.
  ///
  /// In de, this message translates to:
  /// **'Kein passendes Rezept gefunden. Prüfe Mahlzeiten, Personen und Ernährungsformen.'**
  String get planSuggestNoRecipe;

  /// No description provided for @planSuggestNoSlotChosen.
  ///
  /// In de, this message translates to:
  /// **'Wähle mindestens eine Mahlzeit.'**
  String get planSuggestNoSlotChosen;

  /// No description provided for @planSuggestBreakfastHint.
  ///
  /// In de, this message translates to:
  /// **'Frühstück schlägt die App nur aus Rezepten mit dem Tag „frühstück“ vor.'**
  String get planSuggestBreakfastHint;

  /// No description provided for @planSuggestOther.
  ///
  /// In de, this message translates to:
  /// **'Anderes Gericht'**
  String get planSuggestOther;

  /// No description provided for @planSuggestRemove.
  ///
  /// In de, this message translates to:
  /// **'Weglassen'**
  String get planSuggestRemove;

  /// No description provided for @planSuggestShuffle.
  ///
  /// In de, this message translates to:
  /// **'Neu mischen'**
  String get planSuggestShuffle;

  /// No description provided for @planSuggestApply.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Übernehmen} =1{1 Mahlzeit übernehmen} other{{count} Mahlzeiten übernehmen}}'**
  String planSuggestApply(int count);

  /// No description provided for @planSuggestNoOther.
  ///
  /// In de, this message translates to:
  /// **'Es gibt kein anderes passendes Rezept.'**
  String get planSuggestNoOther;

  /// No description provided for @planSuggestDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mahlzeit geplant.} other{{count} Mahlzeiten geplant.}}'**
  String planSuggestDone(int count);

  /// No description provided for @planSuggestChangeQuantity.
  ///
  /// In de, this message translates to:
  /// **'Menge ändern: {quantity}'**
  String planSuggestChangeQuantity(String quantity);

  /// No description provided for @planReasonPantryFull.
  ///
  /// In de, this message translates to:
  /// **'alles da'**
  String get planReasonPantryFull;

  /// No description provided for @planReasonPantryPartial.
  ///
  /// In de, this message translates to:
  /// **'teilweise da'**
  String get planReasonPantryPartial;

  /// No description provided for @planReasonFavorite.
  ///
  /// In de, this message translates to:
  /// **'Favorit'**
  String get planReasonFavorite;

  /// No description provided for @planReasonQuick.
  ///
  /// In de, this message translates to:
  /// **'schnell'**
  String get planReasonQuick;

  /// No description provided for @planReasonLongAgo.
  ///
  /// In de, this message translates to:
  /// **'lange nicht'**
  String get planReasonLongAgo;

  /// No description provided for @planReasonLeftovers.
  ///
  /// In de, this message translates to:
  /// **'verbraucht {names}'**
  String planReasonLeftovers(String names);

  /// No description provided for @planSuggestLeftovers.
  ///
  /// In de, this message translates to:
  /// **'Bald fällig: {names}. Passende Gerichte haben Vorrang.'**
  String planSuggestLeftovers(String names);

  /// No description provided for @planMenuShareWeek.
  ///
  /// In de, this message translates to:
  /// **'Woche teilen'**
  String get planMenuShareWeek;

  /// No description provided for @planMenuImportWeek.
  ///
  /// In de, this message translates to:
  /// **'Geteilte Woche übernehmen'**
  String get planMenuImportWeek;

  /// No description provided for @weekShareNothing.
  ///
  /// In de, this message translates to:
  /// **'In dieser Woche ist nichts geplant.'**
  String get weekShareNothing;

  /// No description provided for @weekShareSubject.
  ///
  /// In de, this message translates to:
  /// **'Wochenplan {week}'**
  String weekShareSubject(String week);

  /// No description provided for @weekImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Geteilte Woche'**
  String get weekImportTitle;

  /// No description provided for @weekImportFrom.
  ///
  /// In de, this message translates to:
  /// **'Geteilt: {week}'**
  String weekImportFrom(String week);

  /// No description provided for @weekImportTarget.
  ///
  /// In de, this message translates to:
  /// **'In welche Woche?'**
  String get weekImportTarget;

  /// No description provided for @weekImportReplace.
  ///
  /// In de, this message translates to:
  /// **'Belegte Mahlzeiten ersetzen'**
  String get weekImportReplace;

  /// No description provided for @weekImportReplaceHint.
  ///
  /// In de, this message translates to:
  /// **'Sonst kommen die geteilten Gerichte dazu.'**
  String get weekImportReplaceHint;

  /// No description provided for @weekImportNew.
  ///
  /// In de, this message translates to:
  /// **'neues Rezept'**
  String get weekImportNew;

  /// No description provided for @weekImportAlready.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mahlzeit ist schon genauso geplant.} other{{count} Mahlzeiten sind schon genauso geplant.}}'**
  String weekImportAlready(int count);

  /// No description provided for @weekImportUnreadable.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mahlzeit lässt sich nicht lesen.} other{{count} Mahlzeiten lassen sich nicht lesen.}}'**
  String weekImportUnreadable(int count);

  /// No description provided for @weekImportEmpty.
  ///
  /// In de, this message translates to:
  /// **'Hier gibt es nichts Neues zu übernehmen.'**
  String get weekImportEmpty;

  /// No description provided for @weekImportApply.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Nichts zu übernehmen} =1{1 Mahlzeit übernehmen} other{{count} Mahlzeiten übernehmen}}'**
  String weekImportApply(int count);

  /// No description provided for @weekImportDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Mahlzeit übernommen.} other{{count} Mahlzeiten übernommen.}}'**
  String weekImportDone(int count);

  /// No description provided for @productHubTitle.
  ///
  /// In de, this message translates to:
  /// **'Produkt'**
  String get productHubTitle;

  /// No description provided for @productHubSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Strichcode, Vorder- und Rückseite einer Verpackung fotografieren. Daraus entsteht ein Rezept mit der Zubereitung von der Packung.'**
  String get productHubSubtitle;

  /// No description provided for @productScreenTitle.
  ///
  /// In de, this message translates to:
  /// **'Produkt importieren'**
  String get productScreenTitle;

  /// No description provided for @productIntro.
  ///
  /// In de, this message translates to:
  /// **'Fotografiere den Strichcode einer Verpackung und dazu Vorder- und Rückseite. Daraus entsteht ein Rezept: die Packung als Zutat, dazu die Zutaten, die du laut Packung brauchst, und die Zubereitung mit Timer. Du prüfst alles, bevor es gespeichert wird.'**
  String get productIntro;

  /// No description provided for @productSectionBarcode.
  ///
  /// In de, this message translates to:
  /// **'Strichcode'**
  String get productSectionBarcode;

  /// No description provided for @productSectionPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos der Packung'**
  String get productSectionPhotos;

  /// No description provided for @productSectionRecipe.
  ///
  /// In de, this message translates to:
  /// **'Rezept'**
  String get productSectionRecipe;

  /// No description provided for @productNumberLabel.
  ///
  /// In de, this message translates to:
  /// **'Nummer unter dem Strichcode'**
  String get productNumberLabel;

  /// No description provided for @productNumberHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 4006381333931'**
  String get productNumberHint;

  /// No description provided for @productLookup.
  ///
  /// In de, this message translates to:
  /// **'Nachschlagen'**
  String get productLookup;

  /// No description provided for @productLookupPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Beim Nachschlagen geht nur die Nummer an Open Food Facts, eine offene Datenbank für Lebensmittel. Gibt es dort ein Produktfoto, lädt die App es. Deine Fotos und Texte bleiben auf deinem Gerät.'**
  String get productLookupPrivacy;

  /// No description provided for @productFoundSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle: Open Food Facts (offene Datenbank, ODbL)'**
  String get productFoundSource;

  /// No description provided for @productNotFound.
  ///
  /// In de, this message translates to:
  /// **'Bei Open Food Facts gibt es zu dieser Nummer kein Produkt. Fotografiere Vorder- und Rückseite oder gib den Namen selbst ein.'**
  String get productNotFound;

  /// No description provided for @productPhotoFront.
  ///
  /// In de, this message translates to:
  /// **'Vorderseite'**
  String get productPhotoFront;

  /// No description provided for @productPhotoBack.
  ///
  /// In de, this message translates to:
  /// **'Rückseite'**
  String get productPhotoBack;

  /// No description provided for @productPhotoFrontHint.
  ///
  /// In de, this message translates to:
  /// **'für den Namen des Produkts'**
  String get productPhotoFrontHint;

  /// No description provided for @productPhotoBackHint.
  ///
  /// In de, this message translates to:
  /// **'für Zubereitung und Zutaten'**
  String get productPhotoBackHint;

  /// No description provided for @productPhotoNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Foto'**
  String get productPhotoNone;

  /// No description provided for @productPhotoRead.
  ///
  /// In de, this message translates to:
  /// **'Text erkannt ({count, plural, =1{1 Zeile} other{{count} Zeilen}})'**
  String productPhotoRead(int count);

  /// No description provided for @productPhotoOnlyCode.
  ///
  /// In de, this message translates to:
  /// **'Nur der Strichcode wurde erkannt'**
  String get productPhotoOnlyCode;

  /// No description provided for @productFrontCamera.
  ///
  /// In de, this message translates to:
  /// **'Vorderseite fotografieren'**
  String get productFrontCamera;

  /// No description provided for @productFrontGallery.
  ///
  /// In de, this message translates to:
  /// **'Vorderseite aus der Galerie wählen'**
  String get productFrontGallery;

  /// No description provided for @productFrontRemove.
  ///
  /// In de, this message translates to:
  /// **'Erkannten Text der Vorderseite entfernen'**
  String get productFrontRemove;

  /// No description provided for @productBackCamera.
  ///
  /// In de, this message translates to:
  /// **'Rückseite fotografieren'**
  String get productBackCamera;

  /// No description provided for @productBackGallery.
  ///
  /// In de, this message translates to:
  /// **'Rückseite aus der Galerie wählen'**
  String get productBackGallery;

  /// No description provided for @productBackRemove.
  ///
  /// In de, this message translates to:
  /// **'Erkannten Text der Rückseite entfernen'**
  String get productBackRemove;

  /// No description provided for @productPhotosTip.
  ///
  /// In de, this message translates to:
  /// **'Halte die Rückseite gerade und bei guter Beleuchtung: Dort steht die Zubereitung. Die Texterkennung läuft auf deinem Gerät, die Fotos werden nirgendwohin gesendet und nicht gespeichert.'**
  String get productPhotosTip;

  /// No description provided for @productBarcodeInPhoto.
  ///
  /// In de, this message translates to:
  /// **'Strichcode im Foto erkannt: {code}'**
  String productBarcodeInPhoto(String code);

  /// No description provided for @productNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Name des Rezepts'**
  String get productNameLabel;

  /// No description provided for @productNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Maggi Fix für Tomaten-Bolognese'**
  String get productNameHint;

  /// No description provided for @productStepsFound.
  ///
  /// In de, this message translates to:
  /// **'Zubereitung: {count, plural, =1{1 Schritt} other{{count} Schritte}} erkannt'**
  String productStepsFound(int count);

  /// No description provided for @productStepsMissing.
  ///
  /// In de, this message translates to:
  /// **'Keine Zubereitung erkannt. Fotografiere die Rückseite oder ergänze die Schritte im Editor.'**
  String get productStepsMissing;

  /// No description provided for @productNeedsFound.
  ///
  /// In de, this message translates to:
  /// **'Zutaten, die du dazu brauchst: {count} erkannt'**
  String productNeedsFound(int count);

  /// No description provided for @productNeedsNone.
  ///
  /// In de, this message translates to:
  /// **'Keine zusätzlichen Zutaten erkannt. Du kannst sie im Editor ergänzen.'**
  String get productNeedsNone;

  /// No description provided for @productCreate.
  ///
  /// In de, this message translates to:
  /// **'Rezept anlegen'**
  String get productCreate;

  /// No description provided for @productToPantry.
  ///
  /// In de, this message translates to:
  /// **'Packung in den Vorrat legen'**
  String get productToPantry;

  /// No description provided for @productPantrySaved.
  ///
  /// In de, this message translates to:
  /// **'{name} liegt jetzt im Vorrat.'**
  String productPantrySaved(String name);

  /// No description provided for @productNothingYet.
  ///
  /// In de, this message translates to:
  /// **'Scanne einen Strichcode, fotografiere die Packung oder gib einen Namen ein.'**
  String get productNothingYet;

  /// No description provided for @productProgressLookup.
  ///
  /// In de, this message translates to:
  /// **'Produkt wird nachgeschlagen …'**
  String get productProgressLookup;

  /// No description provided for @productProgressPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto wird gelesen …'**
  String get productProgressPhoto;

  /// No description provided for @productDraftMissingStep.
  ///
  /// In de, this message translates to:
  /// **'Zubereitung laut Packung. Schritte hier ergänzen.'**
  String get productDraftMissingStep;

  /// No description provided for @productDraftServings.
  ///
  /// In de, this message translates to:
  /// **'Laut Packung für {count} Portionen.'**
  String productDraftServings(int count);

  /// No description provided for @productDraftIngredients.
  ///
  /// In de, this message translates to:
  /// **'Zutaten des Produkts: {text}'**
  String productDraftIngredients(String text);

  /// No description provided for @productDraftSourceOff.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts, Strichcode {code}'**
  String productDraftSourceOff(String code);

  /// No description provided for @productDraftSourcePhoto.
  ///
  /// In de, this message translates to:
  /// **'Produktverpackung (Fotos)'**
  String get productDraftSourcePhoto;

  /// No description provided for @productConsentTitle.
  ///
  /// In de, this message translates to:
  /// **'Produkt bei Open Food Facts nachschlagen?'**
  String get productConsentTitle;

  /// No description provided for @productConsentMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Nummer {code} wird an Open Food Facts (openfoodfacts.org) gesendet, eine offene Datenbank für Lebensmittel. Gibt es dort ein Produktfoto, lädt die App es. Deine Fotos und Texte werden nicht übertragen.'**
  String productConsentMessage(String code);

  /// No description provided for @productConsentRemember.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr fragen'**
  String get productConsentRemember;

  /// No description provided for @productConsentConfirm.
  ///
  /// In de, this message translates to:
  /// **'Nachschlagen'**
  String get productConsentConfirm;

  /// No description provided for @productErrorInvalidBarcode.
  ///
  /// In de, this message translates to:
  /// **'Die Nummer ist nicht gültig. Prüfe die Ziffern unter dem Strichcode (8 oder 13 Stellen).'**
  String get productErrorInvalidBarcode;

  /// No description provided for @productErrorOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zu Open Food Facts. Prüfe dein Netz oder fotografiere stattdessen Vorder- und Rückseite.'**
  String get productErrorOffline;

  /// No description provided for @productErrorTimeout.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts hat nicht rechtzeitig geantwortet. Versuche es noch einmal.'**
  String get productErrorTimeout;

  /// No description provided for @productErrorSecure.
  ///
  /// In de, this message translates to:
  /// **'Die sichere Verbindung zu Open Food Facts ist fehlgeschlagen. Prüfe Datum und Uhrzeit deines Geräts und das Netzwerk.'**
  String get productErrorSecure;

  /// No description provided for @productErrorRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts ist gerade überlastet. Versuche es in einer Minute noch einmal.'**
  String get productErrorRateLimited;

  /// No description provided for @productErrorServer.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts meldet einen Fehler. Versuche es später noch einmal.'**
  String get productErrorServer;

  /// No description provided for @productErrorUnexpected.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts hat unerwartet geantwortet. Versuche es später noch einmal.'**
  String get productErrorUnexpected;

  /// No description provided for @productBarcodeCamera.
  ///
  /// In de, this message translates to:
  /// **'Strichcode fotografieren'**
  String get productBarcodeCamera;

  /// No description provided for @productBarcodeGallery.
  ///
  /// In de, this message translates to:
  /// **'Foto des Strichcodes aus der Galerie wählen'**
  String get productBarcodeGallery;

  /// No description provided for @productBarcodeTip.
  ///
  /// In de, this message translates to:
  /// **'Halte die Kamera etwa 15 cm vor den Strichcode: scharf, gut beleuchtet und möglichst groß im Bild. Die Kamera bedient die Kamera-App deines Telefons, das Foto bleibt auf dem Gerät. Klappt es nicht, tippe die Nummer unter dem Strichcode ein.'**
  String get productBarcodeTip;

  /// No description provided for @productProgressBarcode.
  ///
  /// In de, this message translates to:
  /// **'Strichcode wird gelesen …'**
  String get productProgressBarcode;

  /// No description provided for @productErrorNoBarcode.
  ///
  /// In de, this message translates to:
  /// **'Im Foto wurde kein Strichcode erkannt. Versuche es noch einmal aus etwa 15 cm, scharf und gut beleuchtet, oder tippe die Nummer unter dem Strichcode ein.'**
  String get productErrorNoBarcode;

  /// No description provided for @recipesTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezepte'**
  String get recipesTitle;

  /// No description provided for @recipesSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Rezepte, Zutaten oder Tags suchen'**
  String get recipesSearchHint;

  /// No description provided for @recipesSearchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche leeren'**
  String get recipesSearchClear;

  /// No description provided for @recipesFilterButton.
  ///
  /// In de, this message translates to:
  /// **'Filter und Sortierung'**
  String get recipesFilterButton;

  /// No description provided for @recipesFilterTitle.
  ///
  /// In de, this message translates to:
  /// **'Filter und Sortierung'**
  String get recipesFilterTitle;

  /// No description provided for @recipesFilterSort.
  ///
  /// In de, this message translates to:
  /// **'Sortierung'**
  String get recipesFilterSort;

  /// No description provided for @recipesSortName.
  ///
  /// In de, this message translates to:
  /// **'Name (A–Z)'**
  String get recipesSortName;

  /// No description provided for @recipesSortRecentlyUpdated.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt geändert'**
  String get recipesSortRecentlyUpdated;

  /// No description provided for @recipesSortRecentlyCooked.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gekocht'**
  String get recipesSortRecentlyCooked;

  /// No description provided for @recipesFilterFavorites.
  ///
  /// In de, this message translates to:
  /// **'Nur Favoriten'**
  String get recipesFilterFavorites;

  /// No description provided for @recipesFilterDuration.
  ///
  /// In de, this message translates to:
  /// **'Maximale Dauer'**
  String get recipesFilterDuration;

  /// No description provided for @recipesFilterAnyDuration.
  ///
  /// In de, this message translates to:
  /// **'Beliebig'**
  String get recipesFilterAnyDuration;

  /// No description provided for @recipesFilterDurationUpTo.
  ///
  /// In de, this message translates to:
  /// **'bis {minutes} Min.'**
  String recipesFilterDurationUpTo(int minutes);

  /// No description provided for @recipesFilterDiets.
  ///
  /// In de, this message translates to:
  /// **'Ernährungsform'**
  String get recipesFilterDiets;

  /// No description provided for @recipesFilterPersons.
  ///
  /// In de, this message translates to:
  /// **'Passend für'**
  String get recipesFilterPersons;

  /// No description provided for @recipesFilterPersonsHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt nur Rezepte, die zu allen gewählten Personen passen (Ernährungsformen und Einschränkungen).'**
  String get recipesFilterPersonsHint;

  /// No description provided for @recipesFilterNoPersons.
  ///
  /// In de, this message translates to:
  /// **'Es gibt keine aktiven Personen im Haushalt.'**
  String get recipesFilterNoPersons;

  /// No description provided for @recipesFilterTags.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get recipesFilterTags;

  /// No description provided for @recipesFilterNoTags.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tags vorhanden.'**
  String get recipesFilterNoTags;

  /// No description provided for @recipesFilterAllTags.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} Tags anzeigen'**
  String recipesFilterAllTags(int count);

  /// No description provided for @recipesFilterFewerTags.
  ///
  /// In de, this message translates to:
  /// **'Weniger Tags anzeigen'**
  String get recipesFilterFewerTags;

  /// No description provided for @recipesFilterShowResults.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Rezepte anzeigen} =1{1 Rezept anzeigen} other{{count} Rezepte anzeigen}}'**
  String recipesFilterShowResults(int count);

  /// No description provided for @recipesFilterRemove.
  ///
  /// In de, this message translates to:
  /// **'Filter entfernen: {label}'**
  String recipesFilterRemove(String label);

  /// No description provided for @recipesFilterReset.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get recipesFilterReset;

  /// No description provided for @recipesFilterActive.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Filter aktiv} =1{1 Filter aktiv} other{{count} Filter aktiv}}'**
  String recipesFilterActive(int count);

  /// No description provided for @recipesCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept} other{{count} Rezepte}}'**
  String recipesCount(int count);

  /// No description provided for @recipesCountFiltered.
  ///
  /// In de, this message translates to:
  /// **'{shown} von {total} Rezepten'**
  String recipesCountFiltered(int shown, int total);

  /// No description provided for @recipesYield.
  ///
  /// In de, this message translates to:
  /// **'Menge: {quantity}'**
  String recipesYield(String quantity);

  /// No description provided for @recipesCardDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer {duration}'**
  String recipesCardDuration(String duration);

  /// No description provided for @recipesFavoriteAdd.
  ///
  /// In de, this message translates to:
  /// **'Als Favorit markieren'**
  String get recipesFavoriteAdd;

  /// No description provided for @recipesFavoriteRemove.
  ///
  /// In de, this message translates to:
  /// **'Favorit entfernen'**
  String get recipesFavoriteRemove;

  /// No description provided for @recipesFavoriteLabel.
  ///
  /// In de, this message translates to:
  /// **'Favorit'**
  String get recipesFavoriteLabel;

  /// No description provided for @recipesConsumptionHint.
  ///
  /// In de, this message translates to:
  /// **'Nicht alle Zutaten werden in den Schritten vollständig verbraucht.'**
  String get recipesConsumptionHint;

  /// No description provided for @recipesEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Rezepte'**
  String get recipesEmptyTitle;

  /// No description provided for @recipesEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Lege dein erstes Rezept an oder importiere eines aus Text, PDF, Webseite oder Foto.'**
  String get recipesEmptyMessage;

  /// No description provided for @recipesNoResultsTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine passenden Rezepte'**
  String get recipesNoResultsTitle;

  /// No description provided for @recipesNoResultsMessage.
  ///
  /// In de, this message translates to:
  /// **'Probiere eine andere Suche oder entferne einige Filter.'**
  String get recipesNoResultsMessage;

  /// No description provided for @recipesAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept hinzufügen'**
  String get recipesAddTitle;

  /// No description provided for @recipesNewRecipe.
  ///
  /// In de, this message translates to:
  /// **'Neues Rezept'**
  String get recipesNewRecipe;

  /// No description provided for @recipesNewRecipeSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Selbst eingeben'**
  String get recipesNewRecipeSubtitle;

  /// No description provided for @recipesImportRecipe.
  ///
  /// In de, this message translates to:
  /// **'Rezept importieren'**
  String get recipesImportRecipe;

  /// No description provided for @recipesImportRecipeSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Aus Text, PDF, Weblink, Foto oder Produkt'**
  String get recipesImportRecipeSubtitle;

  /// No description provided for @recipesImportFile.
  ///
  /// In de, this message translates to:
  /// **'Rezeptdatei importieren'**
  String get recipesImportFile;

  /// No description provided for @recipesImportFileSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Datei mit exportierten neXart-cook-Rezepten (.json, .gz)'**
  String get recipesImportFileSubtitle;

  /// No description provided for @recipesSelectMode.
  ///
  /// In de, this message translates to:
  /// **'Mehrere auswählen'**
  String get recipesSelectMode;

  /// No description provided for @recipesSelectionCancel.
  ///
  /// In de, this message translates to:
  /// **'Auswahl beenden'**
  String get recipesSelectionCancel;

  /// No description provided for @recipesSelectedCount.
  ///
  /// In de, this message translates to:
  /// **'{count} ausgewählt'**
  String recipesSelectedCount(int count);

  /// No description provided for @recipesSelectAll.
  ///
  /// In de, this message translates to:
  /// **'Alle auswählen'**
  String get recipesSelectAll;

  /// No description provided for @recipesSelectNone.
  ///
  /// In de, this message translates to:
  /// **'Auswahl aufheben'**
  String get recipesSelectNone;

  /// No description provided for @recipesExportSelected.
  ///
  /// In de, this message translates to:
  /// **'Auswahl exportieren'**
  String get recipesExportSelected;

  /// No description provided for @recipesExportTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Rezept exportieren} other{{count} Rezepte exportieren}}'**
  String recipesExportTitle(int count);

  /// No description provided for @recipesExportIntro.
  ///
  /// In de, this message translates to:
  /// **'Du erhältst eine Datei, die du teilen oder in neXart cook wieder importieren kannst.'**
  String get recipesExportIntro;

  /// No description provided for @recipesExportMinimal.
  ///
  /// In de, this message translates to:
  /// **'Minimal'**
  String get recipesExportMinimal;

  /// No description provided for @recipesExportMinimalDesc.
  ///
  /// In de, this message translates to:
  /// **'Name, Zutaten, Mengen, Schritte, Tags und Dauer. Ohne Bilder, Notizen und Favoriten.'**
  String get recipesExportMinimalDesc;

  /// No description provided for @recipesExportComplete.
  ///
  /// In de, this message translates to:
  /// **'Vollständig'**
  String get recipesExportComplete;

  /// No description provided for @recipesExportCompleteDesc.
  ///
  /// In de, this message translates to:
  /// **'Zusätzlich Bilder, Notizen, Favoriten und Zeitstempel.'**
  String get recipesExportCompleteDesc;

  /// No description provided for @recipesExportSubject.
  ///
  /// In de, this message translates to:
  /// **'Rezepte aus neXart cook'**
  String get recipesExportSubject;

  /// No description provided for @recipesImportPreviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezeptdatei importieren'**
  String get recipesImportPreviewTitle;

  /// No description provided for @recipesImportSummary.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Aus dieser Datei kann kein Rezept importiert werden.} =1{1 Rezept kann importiert werden.} other{{count} Rezepte können importiert werden.}}'**
  String recipesImportSummary(int count);

  /// No description provided for @recipesImportNote.
  ///
  /// In de, this message translates to:
  /// **'Die Rezepte werden als neue Rezepte angelegt. Vorhandene Rezepte bleiben unverändert.'**
  String get recipesImportNote;

  /// No description provided for @recipesImportSkippedTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept wird übersprungen} other{{count} Rezepte werden übersprungen}}'**
  String recipesImportSkippedTitle(int count);

  /// No description provided for @recipesImportUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Die Angaben sind unvollständig oder beschädigt.'**
  String get recipesImportUnreadable;

  /// No description provided for @recipesImportEntryNumber.
  ///
  /// In de, this message translates to:
  /// **'Eintrag {number}'**
  String recipesImportEntryNumber(int number);

  /// No description provided for @recipesImportConsumptionNote.
  ///
  /// In de, this message translates to:
  /// **'Nicht alle Zutaten werden in den Schritten verbraucht (nur ein Hinweis).'**
  String get recipesImportConsumptionNote;

  /// No description provided for @recipesImportConfirm.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept importieren} other{{count} Rezepte importieren}}'**
  String recipesImportConfirm(int count);

  /// No description provided for @recipesImportDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Rezept importiert.} other{{count} Rezepte importiert.}}'**
  String recipesImportDone(int count);

  /// No description provided for @recipesImportEmptyFile.
  ///
  /// In de, this message translates to:
  /// **'Die Datei enthält keine Rezepte.'**
  String get recipesImportEmptyFile;

  /// No description provided for @recipesDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept'**
  String get recipesDetailTitle;

  /// No description provided for @recipesNotFound.
  ///
  /// In de, this message translates to:
  /// **'Dieses Rezept gibt es nicht mehr.'**
  String get recipesNotFound;

  /// No description provided for @recipesMoreActions.
  ///
  /// In de, this message translates to:
  /// **'Weitere Aktionen'**
  String get recipesMoreActions;

  /// No description provided for @recipesServingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Menge anpassen'**
  String get recipesServingsTitle;

  /// No description provided for @recipesServingsDecrease.
  ///
  /// In de, this message translates to:
  /// **'Menge verringern'**
  String get recipesServingsDecrease;

  /// No description provided for @recipesServingsIncrease.
  ///
  /// In de, this message translates to:
  /// **'Menge erhöhen'**
  String get recipesServingsIncrease;

  /// No description provided for @recipesServingsReset.
  ///
  /// In de, this message translates to:
  /// **'Original: {quantity}'**
  String recipesServingsReset(String quantity);

  /// No description provided for @recipesServingsScaled.
  ///
  /// In de, this message translates to:
  /// **'Mengen umgerechnet auf {quantity}.'**
  String recipesServingsScaled(String quantity);

  /// No description provided for @recipesScalingBatch.
  ///
  /// In de, this message translates to:
  /// **'Ganze Ansätze'**
  String get recipesScalingBatch;

  /// No description provided for @recipesScalingBatchHelp.
  ///
  /// In de, this message translates to:
  /// **'Das Rezept liefert immer eine feste Menge, z. B. 1 Packung für 2 Pizzen. Beim Planen werden ganze Ansätze eingeplant, Reste bleiben als Bestand erhalten.'**
  String get recipesScalingBatchHelp;

  /// No description provided for @recipesScalingProportional.
  ///
  /// In de, this message translates to:
  /// **'Anteilig'**
  String get recipesScalingProportional;

  /// No description provided for @recipesScalingProportionalHelp.
  ///
  /// In de, this message translates to:
  /// **'Zutaten werden anteilig berechnet: Für 3 von 4 Portionen werden 75 % der Zutaten gebraucht.'**
  String get recipesScalingProportionalHelp;

  /// No description provided for @recipesIngredients.
  ///
  /// In de, this message translates to:
  /// **'Zutaten'**
  String get recipesIngredients;

  /// No description provided for @recipesIngredientsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Zutaten angegeben.'**
  String get recipesIngredientsEmpty;

  /// No description provided for @recipesSteps.
  ///
  /// In de, this message translates to:
  /// **'Zubereitung'**
  String get recipesSteps;

  /// No description provided for @recipesStepsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Zubereitungsschritte angegeben.'**
  String get recipesStepsEmpty;

  /// No description provided for @recipesStepNumber.
  ///
  /// In de, this message translates to:
  /// **'Schritt {number}'**
  String recipesStepNumber(int number);

  /// No description provided for @recipesStepUses.
  ///
  /// In de, this message translates to:
  /// **'Zutaten:'**
  String get recipesStepUses;

  /// No description provided for @recipesStepTimer.
  ///
  /// In de, this message translates to:
  /// **'Timer {duration}'**
  String recipesStepTimer(String duration);

  /// No description provided for @recipesNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get recipesNotes;

  /// No description provided for @recipesSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle'**
  String get recipesSource;

  /// No description provided for @recipesLastCooked.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gekocht: {date}'**
  String recipesLastCooked(String date);

  /// No description provided for @recipesConsumptionIncomplete.
  ///
  /// In de, this message translates to:
  /// **'Nicht alle Zutaten werden in den Schritten vollständig verbraucht. Das kann zu Abweichungen bei Bestand und Einkaufsliste führen.'**
  String get recipesConsumptionIncomplete;

  /// No description provided for @recipesConsumptionAffected.
  ///
  /// In de, this message translates to:
  /// **'Betroffen: {names}'**
  String recipesConsumptionAffected(String names);

  /// No description provided for @recipesConsumptionFix.
  ///
  /// In de, this message translates to:
  /// **'Prüfen'**
  String get recipesConsumptionFix;

  /// No description provided for @recipesCook.
  ///
  /// In de, this message translates to:
  /// **'Kochen'**
  String get recipesCook;

  /// No description provided for @recipesAddToPlan.
  ///
  /// In de, this message translates to:
  /// **'Zum Wochenplan'**
  String get recipesAddToPlan;

  /// No description provided for @recipesDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Duplizieren'**
  String get recipesDuplicate;

  /// No description provided for @recipesDuplicateName.
  ///
  /// In de, this message translates to:
  /// **'{name} (Kopie)'**
  String recipesDuplicateName(String name);

  /// No description provided for @recipesDuplicated.
  ///
  /// In de, this message translates to:
  /// **'Rezept dupliziert.'**
  String get recipesDuplicated;

  /// No description provided for @recipesShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen und exportieren'**
  String get recipesShare;

  /// No description provided for @recipesDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept löschen?'**
  String get recipesDeleteTitle;

  /// No description provided for @recipesDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ wird endgültig gelöscht. Geplante Mahlzeiten mit diesem Rezept werden aus dem Wochenplan entfernt.'**
  String recipesDeleteMessage(String name);

  /// No description provided for @recipesDeleted.
  ///
  /// In de, this message translates to:
  /// **'Rezept gelöscht.'**
  String get recipesDeleted;

  /// No description provided for @recipesPickerTitle.
  ///
  /// In de, this message translates to:
  /// **'Rezept auswählen'**
  String get recipesPickerTitle;

  /// No description provided for @recipesPickerFitsPersons.
  ///
  /// In de, this message translates to:
  /// **'Passt für ausgewählte Personen'**
  String get recipesPickerFitsPersons;

  /// No description provided for @recipesPickerFitsPersonsNames.
  ///
  /// In de, this message translates to:
  /// **'Passt für: {names}'**
  String recipesPickerFitsPersonsNames(String names);

  /// No description provided for @recipesPickerNoRecipes.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine Rezepte.'**
  String get recipesPickerNoRecipes;

  /// No description provided for @recipesMarkCooked.
  ///
  /// In de, this message translates to:
  /// **'Als gekocht markieren'**
  String get recipesMarkCooked;

  /// No description provided for @recipesMarkedCooked.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ als gekocht vermerkt.'**
  String recipesMarkedCooked(String name);

  /// No description provided for @recipesPickerGroupReady.
  ///
  /// In de, this message translates to:
  /// **'Mit deinem Vorrat machbar'**
  String get recipesPickerGroupReady;

  /// No description provided for @recipesPickerGroupPartial.
  ///
  /// In de, this message translates to:
  /// **'Teilweise machbar'**
  String get recipesPickerGroupPartial;

  /// No description provided for @recipesPickerGroupOther.
  ///
  /// In de, this message translates to:
  /// **'Weitere Rezepte'**
  String get recipesPickerGroupOther;

  /// No description provided for @recipesPickerAvailabilityHint.
  ///
  /// In de, this message translates to:
  /// **'Nach Planung und Vorrat sortiert: oben stehen Gerichte, für die noch alles da ist.'**
  String get recipesPickerAvailabilityHint;

  /// No description provided for @recipesPickerAllAvailable.
  ///
  /// In de, this message translates to:
  /// **'alles da'**
  String get recipesPickerAllAvailable;

  /// No description provided for @recipesPickerPartial.
  ///
  /// In de, this message translates to:
  /// **'{have} von {total} Zutaten da'**
  String recipesPickerPartial(int have, int total);

  /// No description provided for @recipesPickerMissing.
  ///
  /// In de, this message translates to:
  /// **'Es fehlen: {names}{more, plural, =0{} other{ und {more} weitere}}'**
  String recipesPickerMissing(String names, int more);

  /// No description provided for @settingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settingsTitle;

  /// No description provided for @settingsSectionLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsSectionLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In de, this message translates to:
  /// **'Systemsprache'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageGerman.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get settingsLanguageGerman;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageHint.
  ///
  /// In de, this message translates to:
  /// **'Die Sprache wird sofort umgestellt und gespeichert.'**
  String get settingsLanguageHint;

  /// No description provided for @settingsSectionTheme.
  ///
  /// In de, this message translates to:
  /// **'Design'**
  String get settingsSectionTheme;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get settingsThemeDark;

  /// No description provided for @settingsSectionCooking.
  ///
  /// In de, this message translates to:
  /// **'Kochmodus'**
  String get settingsSectionCooking;

  /// No description provided for @settingsVisualAlert.
  ///
  /// In de, this message translates to:
  /// **'Visueller Timer-Alarm'**
  String get settingsVisualAlert;

  /// No description provided for @settingsVisualAlertHint.
  ///
  /// In de, this message translates to:
  /// **'Läuft ein Timer ab, wird der Alarm zusätzlich in Korall und Petrol angezeigt. Hilfreich bei Lärm oder wenn du schlecht hörst.'**
  String get settingsVisualAlertHint;

  /// No description provided for @settingsReduceMotion.
  ///
  /// In de, this message translates to:
  /// **'Bewegung reduzieren'**
  String get settingsReduceMotion;

  /// No description provided for @settingsReduceMotionHint.
  ///
  /// In de, this message translates to:
  /// **'Die App verzichtet auf unnötige Animationen. Der visuelle Timer-Alarm bleibt sichtbar, blinkt dann aber nicht. Die Systemeinstellung „Animationen entfernen“ wird zusätzlich beachtet.'**
  String get settingsReduceMotionHint;

  /// No description provided for @settingsHaptics.
  ///
  /// In de, this message translates to:
  /// **'Haptisches Feedback'**
  String get settingsHaptics;

  /// No description provided for @settingsHapticsHint.
  ///
  /// In de, this message translates to:
  /// **'Kurze Vibration beim Weiterschalten im Kochmodus und beim Timer-Alarm, wenn dein Gerät das unterstützt.'**
  String get settingsHapticsHint;

  /// No description provided for @settingsKeepScreenOn.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm anlassen'**
  String get settingsKeepScreenOn;

  /// No description provided for @settingsKeepScreenOnHint.
  ///
  /// In de, this message translates to:
  /// **'Der Bildschirm bleibt im Kochmodus eingeschaltet, damit er beim Kochen nicht dunkel wird.'**
  String get settingsKeepScreenOnHint;

  /// No description provided for @settingsSectionCategories.
  ///
  /// In de, this message translates to:
  /// **'Warengruppen'**
  String get settingsSectionCategories;

  /// No description provided for @settingsCategoriesHint.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsartikel werden nach Warengruppen sortiert. Die Standardgruppen sind fest, eigene Gruppen kannst du anlegen und wieder löschen.'**
  String get settingsCategoriesHint;

  /// No description provided for @settingsCategoriesSystem.
  ///
  /// In de, this message translates to:
  /// **'Standardgruppen'**
  String get settingsCategoriesSystem;

  /// No description provided for @settingsCategoriesCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigene Gruppen'**
  String get settingsCategoriesCustom;

  /// No description provided for @settingsCategoriesNoCustom.
  ///
  /// In de, this message translates to:
  /// **'Noch keine eigenen Gruppen.'**
  String get settingsCategoriesNoCustom;

  /// No description provided for @settingsCategoryAdd.
  ///
  /// In de, this message translates to:
  /// **'Eigene Gruppe hinzufügen'**
  String get settingsCategoryAdd;

  /// No description provided for @settingsCategoryAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Warengruppe'**
  String get settingsCategoryAddTitle;

  /// No description provided for @settingsCategoryName.
  ///
  /// In de, this message translates to:
  /// **'Name der Gruppe'**
  String get settingsCategoryName;

  /// No description provided for @settingsCategoryErrorEmpty.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get settingsCategoryErrorEmpty;

  /// No description provided for @settingsCategoryErrorDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Eine Gruppe mit diesem Namen gibt es schon.'**
  String get settingsCategoryErrorDuplicate;

  /// No description provided for @settingsCategoryDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Gruppe „{name}“ löschen?'**
  String settingsCategoryDeleteTitle(String name);

  /// No description provided for @settingsCategoryDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'Manuelle Einkaufsartikel in dieser Gruppe wandern nach „Sonstiges“. Rezepte bleiben unverändert.'**
  String get settingsCategoryDeleteMessage;

  /// No description provided for @settingsCategoryAdded.
  ///
  /// In de, this message translates to:
  /// **'Gruppe „{name}“ hinzugefügt.'**
  String settingsCategoryAdded(String name);

  /// No description provided for @settingsCategoryDeleted.
  ///
  /// In de, this message translates to:
  /// **'Gruppe „{name}“ gelöscht.'**
  String settingsCategoryDeleted(String name);

  /// No description provided for @settingsCategoryDeleteTooltip.
  ///
  /// In de, this message translates to:
  /// **'Gruppe „{name}“ löschen'**
  String settingsCategoryDeleteTooltip(String name);

  /// No description provided for @settingsCategorySystemSemantics.
  ///
  /// In de, this message translates to:
  /// **'{name}, Standardgruppe'**
  String settingsCategorySystemSemantics(String name);

  /// No description provided for @settingsSectionData.
  ///
  /// In de, this message translates to:
  /// **'Daten'**
  String get settingsSectionData;

  /// No description provided for @settingsBackupTile.
  ///
  /// In de, this message translates to:
  /// **'Backup und Wiederherstellung'**
  String get settingsBackupTile;

  /// No description provided for @settingsBackupTileHint.
  ///
  /// In de, this message translates to:
  /// **'Daten als Datei sichern, optional mit Passwort verschlüsselt, oder aus einer Datei wiederherstellen.'**
  String get settingsBackupTileHint;

  /// No description provided for @settingsSectionPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutz'**
  String get settingsSectionPrivacy;

  /// No description provided for @settingsPrivacyOffline.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten bleiben auf deinem Gerät. neXart cook arbeitet offline, sammelt keine Telemetrie und überträgt von sich aus nichts an Dritte.'**
  String get settingsPrivacyOffline;

  /// No description provided for @settingsPrivacyInternet.
  ///
  /// In de, this message translates to:
  /// **'Das Internet wird nur genutzt, wenn du es ausdrücklich auslöst: beim Import eines Rezepts von einer Webseite, beim Nachschlagen eines Produkts über seinen Strichcode (nur die Nummer geht an Open Food Facts), bei der Online-Suche nach Produkten und Fotos (nur deine Suchwörter gehen an Open Food Facts bzw. Wikimedia Commons, Fotos werden von dort geladen) und beim Senden der Einkaufsliste an dein Bring!-Konto bzw. beim Abgleich mit deiner Bring!-Liste (dabei lädt die App auch Bring!s öffentliche Artikelnamen). Backups und Einkaufslisten gibst du sonst selbst über das Teilen-Menü weiter – du entscheidest, wohin. Der Abgleich im WLAN überträgt verschlüsselt nur zwischen deinen Handys im selben Netz.'**
  String get settingsPrivacyInternet;

  /// No description provided for @settingsSectionLimits.
  ///
  /// In de, this message translates to:
  /// **'Bekannte Einschränkungen'**
  String get settingsSectionLimits;

  /// No description provided for @settingsLimitTimer.
  ///
  /// In de, this message translates to:
  /// **'Läuft ein Timer ab, während die App geschlossen oder im Hintergrund ist, gibt es keine Benachrichtigung. Die Restzeit wird korrekt weitergerechnet, der Alarm erscheint aber erst, wenn du die App wieder öffnest.'**
  String get settingsLimitTimer;

  /// No description provided for @settingsLimitOcr.
  ///
  /// In de, this message translates to:
  /// **'Die Texterkennung bei Fotos und das Lesen von PDFs arbeiten heuristisch. Prüfe importierte Rezepte immer, bevor du sie speicherst.'**
  String get settingsLimitOcr;

  /// No description provided for @settingsLimitBring.
  ///
  /// In de, this message translates to:
  /// **'Bring! wird über seine inoffizielle Schnittstelle angesprochen. Ändert Bring! sie, kann das Senden ausfallen; dann hilft das Teilen-Menü. Bring! nimmt von anderen Apps sonst nur Rezept-Links an.'**
  String get settingsLimitBring;

  /// No description provided for @settingsLimitBackup.
  ///
  /// In de, this message translates to:
  /// **'Es gibt keine automatische Sicherung und keine Synchronisierung zwischen Geräten. Erstelle regelmäßig ein Backup.'**
  String get settingsLimitBackup;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In de, this message translates to:
  /// **'Über neXart cook'**
  String get settingsSectionAbout;

  /// No description provided for @settingsAboutTagline.
  ///
  /// In de, this message translates to:
  /// **'Rezepte, Wochenplan und Einkaufsliste – offline auf deinem Gerät.'**
  String get settingsAboutTagline;

  /// No description provided for @settingsAboutVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String settingsAboutVersion(String version);

  /// No description provided for @settingsLicenses.
  ///
  /// In de, this message translates to:
  /// **'Open-Source-Lizenzen'**
  String get settingsLicenses;

  /// No description provided for @settingsLicensesHint.
  ///
  /// In de, this message translates to:
  /// **'Verwendete Bibliotheken, darunter Tesseract für die Texterkennung.'**
  String get settingsLicensesHint;

  /// No description provided for @settingsWebConsent.
  ///
  /// In de, this message translates to:
  /// **'Weblink-Import ohne Rückfrage'**
  String get settingsWebConsent;

  /// No description provided for @settingsWebConsentHint.
  ///
  /// In de, this message translates to:
  /// **'Wenn aktiv, lädt der Weblink-Import die Webseite direkt, ohne vorher zu fragen. Sonst bestätigst du jeden Abruf.'**
  String get settingsWebConsentHint;

  /// No description provided for @settingsPrivacyScanner.
  ///
  /// In de, this message translates to:
  /// **'Strichcodes und Texte auf Verpackungen liest die App aus Fotos, die du mit der Kamera-App deines Telefons machst, vollständig auf dem Gerät. Die App braucht dafür keine Kamera-Berechtigung und schickt weder Fotos noch Nutzungsdaten irgendwohin.'**
  String get settingsPrivacyScanner;

  /// No description provided for @settingsProductConsent.
  ///
  /// In de, this message translates to:
  /// **'Produktsuche ohne Rückfrage'**
  String get settingsProductConsent;

  /// No description provided for @settingsProductConsentHint.
  ///
  /// In de, this message translates to:
  /// **'Wenn aktiv, schlägt der Produkt-Import die Nummer direkt bei Open Food Facts nach, ohne vorher zu fragen. Sonst bestätigst du jede Suche.'**
  String get settingsProductConsentHint;

  /// No description provided for @settingsOnlineConsent.
  ///
  /// In de, this message translates to:
  /// **'Online-Suche ohne Rückfrage'**
  String get settingsOnlineConsent;

  /// No description provided for @settingsOnlineConsentHint.
  ///
  /// In de, this message translates to:
  /// **'Wenn aktiv, schickt die Suche nach Produkten und Fotos deine Suchwörter ohne weitere Frage an Open Food Facts bzw. Wikimedia Commons.'**
  String get settingsOnlineConsentHint;

  /// No description provided for @settingsLimitProduct.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts kennt nicht jedes Produkt, und die Angaben stammen von Freiwilligen: Namen können Tippfehler haben, Mengen fehlen. Eine Zubereitung liefert die Datenbank in der Regel nicht. Sie kommt aus der Texterkennung eines Fotos der Rückseite und muss geprüft werden. Strichcodes liest die App aus Fotos; bei unscharfen Aufnahmen hilft das Eintippen der Nummer.'**
  String get settingsLimitProduct;

  /// No description provided for @settingsPrivacyVoice.
  ///
  /// In de, this message translates to:
  /// **'Die Sprachsteuerung im Kochmodus nutzt ausschließlich die Spracherkennung auf dem Gerät und hört nur zu, solange sie dort eingeschaltet ist. Kein Ton verlässt das Handy.'**
  String get settingsPrivacyVoice;

  /// No description provided for @shoppingTitle.
  ///
  /// In de, this message translates to:
  /// **'Einkauf'**
  String get shoppingTitle;

  /// No description provided for @shoppingWeekLabel.
  ///
  /// In de, this message translates to:
  /// **'KW {week}'**
  String shoppingWeekLabel(int week);

  /// No description provided for @shoppingWeekRange.
  ///
  /// In de, this message translates to:
  /// **'{start} – {end}'**
  String shoppingWeekRange(String start, String end);

  /// No description provided for @shoppingWeekCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle Woche'**
  String get shoppingWeekCurrent;

  /// No description provided for @shoppingWeekPrevious.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Woche'**
  String get shoppingWeekPrevious;

  /// No description provided for @shoppingWeekNext.
  ///
  /// In de, this message translates to:
  /// **'Nächste Woche'**
  String get shoppingWeekNext;

  /// No description provided for @shoppingWeekFollowPlan.
  ///
  /// In de, this message translates to:
  /// **'Wie Wochenplan'**
  String get shoppingWeekFollowPlan;

  /// No description provided for @shoppingWeekInfo.
  ///
  /// In de, this message translates to:
  /// **'Reste aus früheren Mahlzeiten der aktuellen Woche werden angerechnet. Du kaufst nur, was wirklich fehlt.'**
  String get shoppingWeekInfo;

  /// No description provided for @shoppingProgress.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total} erledigt'**
  String shoppingProgress(int done, int total);

  /// No description provided for @shoppingProgressAllDone.
  ///
  /// In de, this message translates to:
  /// **'Alles erledigt'**
  String get shoppingProgressAllDone;

  /// No description provided for @shoppingPantryButton.
  ///
  /// In de, this message translates to:
  /// **'Vorrat verwalten'**
  String get shoppingPantryButton;

  /// No description provided for @shoppingAddItem.
  ///
  /// In de, this message translates to:
  /// **'Artikel hinzufügen'**
  String get shoppingAddItem;

  /// No description provided for @shoppingMenuClearChecked.
  ///
  /// In de, this message translates to:
  /// **'Abgehakte entfernen'**
  String get shoppingMenuClearChecked;

  /// No description provided for @shoppingMenuUncheckAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Haken zurücksetzen'**
  String get shoppingMenuUncheckAll;

  /// No description provided for @shoppingClearCheckedTitle.
  ///
  /// In de, this message translates to:
  /// **'Abgehakte Artikel entfernen?'**
  String get shoppingClearCheckedTitle;

  /// No description provided for @shoppingClearCheckedMessage.
  ///
  /// In de, this message translates to:
  /// **'Abgehakte manuelle Artikel werden gelöscht. Abgehakte Artikel aus dem Wochenplan werden wieder als offen markiert, weil sie aus dem Wochenplan berechnet werden.'**
  String get shoppingClearCheckedMessage;

  /// No description provided for @shoppingNothingChecked.
  ///
  /// In de, this message translates to:
  /// **'Es ist nichts abgehakt.'**
  String get shoppingNothingChecked;

  /// No description provided for @shoppingClearedSnack.
  ///
  /// In de, this message translates to:
  /// **'Abgehakte Artikel entfernt.'**
  String get shoppingClearedSnack;

  /// No description provided for @shoppingUncheckedSnack.
  ///
  /// In de, this message translates to:
  /// **'Alle Haken zurückgesetzt.'**
  String get shoppingUncheckedSnack;

  /// No description provided for @shoppingSourceAuto.
  ///
  /// In de, this message translates to:
  /// **'Aus dem Wochenplan'**
  String get shoppingSourceAuto;

  /// No description provided for @shoppingSourceManual.
  ///
  /// In de, this message translates to:
  /// **'Manuell hinzugefügt'**
  String get shoppingSourceManual;

  /// No description provided for @shoppingStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'offen'**
  String get shoppingStatusOpen;

  /// No description provided for @shoppingStatusDone.
  ///
  /// In de, this message translates to:
  /// **'erledigt'**
  String get shoppingStatusDone;

  /// No description provided for @shoppingLineSemantics.
  ///
  /// In de, this message translates to:
  /// **'{item}, {status}'**
  String shoppingLineSemantics(String item, String status);

  /// No description provided for @shoppingGroupOpen.
  ///
  /// In de, this message translates to:
  /// **'{count} offen'**
  String shoppingGroupOpen(int count);

  /// No description provided for @shoppingEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Nichts zu kaufen'**
  String get shoppingEmptyTitle;

  /// No description provided for @shoppingEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Plane Mahlzeiten im Wochenplan – dann erscheint hier, was dir fehlt.'**
  String get shoppingEmptyMessage;

  /// No description provided for @shoppingEmptyManualHint.
  ///
  /// In de, this message translates to:
  /// **'Du kannst auch eigene Artikel von Hand hinzufügen, zum Beispiel Zahnpasta oder Getränke.'**
  String get shoppingEmptyManualHint;

  /// No description provided for @shoppingShareHeader.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsliste {weekLabel} ({range})'**
  String shoppingShareHeader(String weekLabel, String range);

  /// No description provided for @shoppingShareSubject.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsliste'**
  String get shoppingShareSubject;

  /// No description provided for @shoppingShareNothing.
  ///
  /// In de, this message translates to:
  /// **'Es gibt nichts zu teilen: Alle Artikel sind erledigt.'**
  String get shoppingShareNothing;

  /// No description provided for @shoppingShareFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Liste konnte nicht geteilt werden. Bitte versuche es noch einmal.'**
  String get shoppingShareFailed;

  /// No description provided for @shoppingDialogEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Artikel bearbeiten'**
  String get shoppingDialogEditTitle;

  /// No description provided for @shoppingFieldName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get shoppingFieldName;

  /// No description provided for @shoppingFieldAmount.
  ///
  /// In de, this message translates to:
  /// **'Menge (optional)'**
  String get shoppingFieldAmount;

  /// No description provided for @shoppingFieldAmountRequired.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get shoppingFieldAmountRequired;

  /// No description provided for @shoppingFieldAmountHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 500 oder 1,5'**
  String get shoppingFieldAmountHint;

  /// No description provided for @shoppingFieldUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get shoppingFieldUnit;

  /// No description provided for @shoppingFieldCategory.
  ///
  /// In de, this message translates to:
  /// **'Warengruppe'**
  String get shoppingFieldCategory;

  /// No description provided for @shoppingErrorName.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get shoppingErrorName;

  /// No description provided for @shoppingErrorAmount.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine Zahl größer als 0 ein, z. B. 1,5 oder 1/2.'**
  String get shoppingErrorAmount;

  /// No description provided for @shoppingErrorAmountRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine Menge größer als 0 ein.'**
  String get shoppingErrorAmountRequired;

  /// No description provided for @shoppingItemAdded.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ hinzugefügt.'**
  String shoppingItemAdded(String name);

  /// No description provided for @shoppingItemDeleted.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ gelöscht.'**
  String shoppingItemDeleted(String name);

  /// No description provided for @shoppingItemActions.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für {name}'**
  String shoppingItemActions(String name);

  /// No description provided for @shoppingPantryTitle.
  ///
  /// In de, this message translates to:
  /// **'Vorrat'**
  String get shoppingPantryTitle;

  /// No description provided for @shoppingPantryInfo.
  ///
  /// In de, this message translates to:
  /// **'Hier steht, was du zu Hause hast. Was du auf der Einkaufsliste abhakst, landet automatisch hier; beim Kochen wird es wieder abgezogen. Vorhandene Zutaten mindern den Einkaufsbedarf, wenn Name und Einheit zum Rezept passen (kg und g ja, Stück und g nein). Mit Haltbarkeitsdatum siehst du, was bald weg muss.'**
  String get shoppingPantryInfo;

  /// No description provided for @shoppingPantryEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Vorrat ist leer'**
  String get shoppingPantryEmptyTitle;

  /// No description provided for @shoppingPantryEmptyMessage.
  ///
  /// In de, this message translates to:
  /// **'Hier landet, was du auf der Einkaufsliste abhakst. Du kannst auch von Hand Zutaten hinzufügen, zum Beispiel 1 kg Mehl. Dann kaufst du sie nur, wenn sie wirklich fehlen.'**
  String get shoppingPantryEmptyMessage;

  /// No description provided for @shoppingPantryAdd.
  ///
  /// In de, this message translates to:
  /// **'Zutat hinzufügen'**
  String get shoppingPantryAdd;

  /// No description provided for @shoppingPantryEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Vorrat bearbeiten'**
  String get shoppingPantryEditTitle;

  /// No description provided for @shoppingPantryNameHint.
  ///
  /// In de, this message translates to:
  /// **'Wie in der Zutatenliste, z. B. „Mehl“'**
  String get shoppingPantryNameHint;

  /// No description provided for @shoppingPantryRemoved.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ aus dem Vorrat entfernt.'**
  String shoppingPantryRemoved(String name);

  /// No description provided for @shoppingPantryBought.
  ///
  /// In de, this message translates to:
  /// **'gekauft'**
  String get shoppingPantryBought;

  /// No description provided for @shoppingSuggestIngredient.
  ///
  /// In de, this message translates to:
  /// **'Zutat'**
  String get shoppingSuggestIngredient;

  /// No description provided for @shoppingSuggestEarlier.
  ///
  /// In de, this message translates to:
  /// **'früher'**
  String get shoppingSuggestEarlier;

  /// No description provided for @shoppingSuggestRecipe.
  ///
  /// In de, this message translates to:
  /// **'Rezept'**
  String get shoppingSuggestRecipe;

  /// No description provided for @shoppingQuickAddHint.
  ///
  /// In de, this message translates to:
  /// **'Schnell hinzufügen, z. B. 2 l Milch'**
  String get shoppingQuickAddHint;

  /// No description provided for @shoppingQuickAdd.
  ///
  /// In de, this message translates to:
  /// **'Schnell hinzufügen'**
  String get shoppingQuickAdd;

  /// No description provided for @shoppingQuickAddedOne.
  ///
  /// In de, this message translates to:
  /// **'„{name}“ hinzugefügt.'**
  String shoppingQuickAddedOne(String name);

  /// No description provided for @shoppingQuickAddedMany.
  ///
  /// In de, this message translates to:
  /// **'{count} Artikel hinzugefügt.'**
  String shoppingQuickAddedMany(int count);

  /// No description provided for @shoppingStartMode.
  ///
  /// In de, this message translates to:
  /// **'Einkaufen starten'**
  String get shoppingStartMode;

  /// No description provided for @shoppingModeTitle.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsmodus'**
  String get shoppingModeTitle;

  /// No description provided for @shoppingModeProgress.
  ///
  /// In de, this message translates to:
  /// **'{done} von {total} im Wagen'**
  String shoppingModeProgress(int done, int total);

  /// No description provided for @shoppingModeAllDone.
  ///
  /// In de, this message translates to:
  /// **'Alles im Wagen!'**
  String get shoppingModeAllDone;

  /// No description provided for @shoppingModeDone.
  ///
  /// In de, this message translates to:
  /// **'Im Wagen ({count})'**
  String shoppingModeDone(int count);

  /// No description provided for @shoppingModeFinish.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get shoppingModeFinish;

  /// No description provided for @shoppingModeEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für diese Woche steht nichts auf der Liste.'**
  String get shoppingModeEmpty;

  /// No description provided for @shoppingAisleOrder.
  ///
  /// In de, this message translates to:
  /// **'Reihenfolge im Laden'**
  String get shoppingAisleOrder;

  /// No description provided for @shoppingAisleOrderHint.
  ///
  /// In de, this message translates to:
  /// **'Bring die Abteilungen in die Reihenfolge, in der du durch deinen Laden gehst. Liste und Einkaufsmodus folgen ihr.'**
  String get shoppingAisleOrderHint;

  /// No description provided for @shoppingAisleUp.
  ///
  /// In de, this message translates to:
  /// **'{name} nach oben'**
  String shoppingAisleUp(String name);

  /// No description provided for @shoppingAisleDown.
  ///
  /// In de, this message translates to:
  /// **'{name} nach unten'**
  String shoppingAisleDown(String name);

  /// No description provided for @shoppingAisleReset.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get shoppingAisleReset;

  /// No description provided for @pantryDueTitle.
  ///
  /// In de, this message translates to:
  /// **'Bald fällig'**
  String get pantryDueTitle;

  /// No description provided for @pantryOtherTitle.
  ///
  /// In de, this message translates to:
  /// **'Weiterer Vorrat'**
  String get pantryOtherTitle;

  /// No description provided for @pantryExpiredHint.
  ///
  /// In de, this message translates to:
  /// **'Abgelaufenes zählt nicht mehr für Einkaufsliste und Vorschläge. Ist es noch gut, ändere das Datum.'**
  String get pantryExpiredHint;

  /// No description provided for @pantryExpired.
  ///
  /// In de, this message translates to:
  /// **'abgelaufen am {date}'**
  String pantryExpired(String date);

  /// No description provided for @pantryExpiresToday.
  ///
  /// In de, this message translates to:
  /// **'läuft heute ab'**
  String get pantryExpiresToday;

  /// No description provided for @pantryExpiresTomorrow.
  ///
  /// In de, this message translates to:
  /// **'läuft morgen ab'**
  String get pantryExpiresTomorrow;

  /// No description provided for @pantryDaysLeft.
  ///
  /// In de, this message translates to:
  /// **'noch {count} Tage'**
  String pantryDaysLeft(int count);

  /// No description provided for @pantryBestBefore.
  ///
  /// In de, this message translates to:
  /// **'haltbar bis {date}'**
  String pantryBestBefore(String date);

  /// No description provided for @pantryExpiryLabel.
  ///
  /// In de, this message translates to:
  /// **'Haltbar bis (optional)'**
  String get pantryExpiryLabel;

  /// No description provided for @pantryExpiry3Days.
  ///
  /// In de, this message translates to:
  /// **'3 Tage'**
  String get pantryExpiry3Days;

  /// No description provided for @pantryExpiry1Week.
  ///
  /// In de, this message translates to:
  /// **'1 Woche'**
  String get pantryExpiry1Week;

  /// No description provided for @pantryExpiry2Weeks.
  ///
  /// In de, this message translates to:
  /// **'2 Wochen'**
  String get pantryExpiry2Weeks;

  /// No description provided for @pantryExpiry1Month.
  ///
  /// In de, this message translates to:
  /// **'1 Monat'**
  String get pantryExpiry1Month;

  /// No description provided for @pantryExpiryPick.
  ///
  /// In de, this message translates to:
  /// **'Datum …'**
  String get pantryExpiryPick;

  /// No description provided for @pantryExpiryNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Datum'**
  String get pantryExpiryNone;

  /// No description provided for @pantryLeftoversTitle.
  ///
  /// In de, this message translates to:
  /// **'Reste verwerten'**
  String get pantryLeftoversTitle;

  /// No description provided for @pantryLeftoversUses.
  ///
  /// In de, this message translates to:
  /// **'verbraucht {names}'**
  String pantryLeftoversUses(String names);

  /// No description provided for @pantryLeftoversPlan.
  ///
  /// In de, this message translates to:
  /// **'Einplanen: {name}'**
  String pantryLeftoversPlan(String name);

  /// No description provided for @pantryLeftoversNone.
  ///
  /// In de, this message translates to:
  /// **'Noch kein passendes Rezept für {names}.'**
  String pantryLeftoversNone(String names);

  /// No description provided for @pantryLeftoversPlanned.
  ///
  /// In de, this message translates to:
  /// **'Alles bald Fällige ist schon eingeplant.'**
  String get pantryLeftoversPlanned;

  /// No description provided for @shelfLifeTitle.
  ///
  /// In de, this message translates to:
  /// **'Wie lange ist das haltbar?'**
  String get shelfLifeTitle;

  /// No description provided for @shelfLifeIntro.
  ///
  /// In de, this message translates to:
  /// **'Mit einem Datum erinnert dich die App rechtzeitig und schlägt passende Rezepte vor.'**
  String get shelfLifeIntro;

  /// No description provided for @shelfLifeAction.
  ///
  /// In de, this message translates to:
  /// **'Haltbarkeit eintragen'**
  String get shelfLifeAction;

  /// No description provided for @shelfLifeSnackAction.
  ///
  /// In de, this message translates to:
  /// **'Haltbarkeit'**
  String get shelfLifeSnackAction;

  /// No description provided for @pantryLeftoversInPlan.
  ///
  /// In de, this message translates to:
  /// **'Schon eingeplant: {names}'**
  String pantryLeftoversInPlan(String names);

  /// No description provided for @syncTitle.
  ///
  /// In de, this message translates to:
  /// **'Abgleich im WLAN'**
  String get syncTitle;

  /// No description provided for @syncSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Mit einem anderen Handy im Haushalt'**
  String get syncSubtitle;

  /// No description provided for @syncIntro.
  ///
  /// In de, this message translates to:
  /// **'Gleicht Rezepte, Wochenplan, Einkauf, Vorrat und Personen mit einem anderen Handy ab. Beide müssen im selben WLAN sein; nichts geht ins Internet.'**
  String get syncIntro;

  /// No description provided for @syncDeviceName.
  ///
  /// In de, this message translates to:
  /// **'Name dieses Handys'**
  String get syncDeviceName;

  /// No description provided for @syncWait.
  ///
  /// In de, this message translates to:
  /// **'Auf das andere Handy warten'**
  String get syncWait;

  /// No description provided for @syncWaitHint.
  ///
  /// In de, this message translates to:
  /// **'Auf einem der beiden Handys.'**
  String get syncWaitHint;

  /// No description provided for @syncJoin.
  ///
  /// In de, this message translates to:
  /// **'Mit wartendem Handy verbinden'**
  String get syncJoin;

  /// No description provided for @syncJoinHint.
  ///
  /// In de, this message translates to:
  /// **'Auf dem anderen Handy.'**
  String get syncJoinHint;

  /// No description provided for @syncRules.
  ///
  /// In de, this message translates to:
  /// **'Beim ersten Mal wird alles zusammengelegt. Danach wandern Änderungen und Löschungen mit. Wurde dasselbe auf beiden geändert, gilt beim Rezept die neuere Fassung, sonst im Zweifel das wartende Handy. Einstellungen bleiben auf jedem Handy.'**
  String get syncRules;

  /// No description provided for @syncWaiting.
  ///
  /// In de, this message translates to:
  /// **'Warte auf das andere Handy …'**
  String get syncWaiting;

  /// No description provided for @syncWaitingHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle dort „Mit wartendem Handy verbinden“. Erscheint dieses Handy dort nicht, tippe dort diese Adresse ein:'**
  String get syncWaitingHint;

  /// No description provided for @syncNoAddress.
  ///
  /// In de, this message translates to:
  /// **'Keine WLAN-Adresse gefunden. Ist das WLAN an?'**
  String get syncNoAddress;

  /// No description provided for @syncSearching.
  ///
  /// In de, this message translates to:
  /// **'Suche wartende Handys …'**
  String get syncSearching;

  /// No description provided for @syncUnnamed.
  ///
  /// In de, this message translates to:
  /// **'Handy'**
  String get syncUnnamed;

  /// No description provided for @syncManualLabel.
  ///
  /// In de, this message translates to:
  /// **'Adresse des anderen Handys'**
  String get syncManualLabel;

  /// No description provided for @syncAddressError.
  ///
  /// In de, this message translates to:
  /// **'Gib die Adresse so ein, wie sie das andere Handy zeigt, z. B. 192.168.1.23.'**
  String get syncAddressError;

  /// No description provided for @syncConnect.
  ///
  /// In de, this message translates to:
  /// **'Verbinden'**
  String get syncConnect;

  /// No description provided for @syncConnecting.
  ///
  /// In de, this message translates to:
  /// **'Verbinde …'**
  String get syncConnecting;

  /// No description provided for @syncCompare.
  ///
  /// In de, this message translates to:
  /// **'Zeigt das andere Handy dieselbe Zahl?'**
  String get syncCompare;

  /// No description provided for @syncCompareHint.
  ///
  /// In de, this message translates to:
  /// **'Nur wenn die Zahlen gleich sind, hört niemand mit.'**
  String get syncCompareHint;

  /// No description provided for @syncCompareYes.
  ///
  /// In de, this message translates to:
  /// **'Ja, abgleichen'**
  String get syncCompareYes;

  /// No description provided for @syncCompareNo.
  ///
  /// In de, this message translates to:
  /// **'Nein, abbrechen'**
  String get syncCompareNo;

  /// No description provided for @syncWaitingConfirm.
  ///
  /// In de, this message translates to:
  /// **'Warte auf die Bestätigung am anderen Handy …'**
  String get syncWaitingConfirm;

  /// No description provided for @syncRunning.
  ///
  /// In de, this message translates to:
  /// **'Gleiche ab …'**
  String get syncRunning;

  /// No description provided for @syncDone.
  ///
  /// In de, this message translates to:
  /// **'Abgeglichen mit {name}.'**
  String syncDone(String name);

  /// No description provided for @syncNoChanges.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Handy hat sich nichts geändert.'**
  String get syncNoChanges;

  /// No description provided for @syncChangesHere.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Handy:'**
  String get syncChangesHere;

  /// No description provided for @syncAdded.
  ///
  /// In de, this message translates to:
  /// **'{count} neu'**
  String syncAdded(int count);

  /// No description provided for @syncChanged.
  ///
  /// In de, this message translates to:
  /// **'{count} geändert'**
  String syncChanged(int count);

  /// No description provided for @syncRemoved.
  ///
  /// In de, this message translates to:
  /// **'{count} entfernt'**
  String syncRemoved(int count);

  /// No description provided for @syncKindCategories.
  ///
  /// In de, this message translates to:
  /// **'Warengruppen'**
  String get syncKindCategories;

  /// No description provided for @syncKindPersons.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get syncKindPersons;

  /// No description provided for @syncKindRecipes.
  ///
  /// In de, this message translates to:
  /// **'Rezepte'**
  String get syncKindRecipes;

  /// No description provided for @syncKindMeals.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeiten'**
  String get syncKindMeals;

  /// No description provided for @syncKindShopping.
  ///
  /// In de, this message translates to:
  /// **'Einkaufsartikel'**
  String get syncKindShopping;

  /// No description provided for @syncKindChecks.
  ///
  /// In de, this message translates to:
  /// **'Abgehakt'**
  String get syncKindChecks;

  /// No description provided for @syncKindPantry.
  ///
  /// In de, this message translates to:
  /// **'Vorrat'**
  String get syncKindPantry;

  /// No description provided for @syncErrorUnreachable.
  ///
  /// In de, this message translates to:
  /// **'Das andere Handy ist nicht erreichbar. Sind beide im selben WLAN, und wartet es noch?'**
  String get syncErrorUnreachable;

  /// No description provided for @syncErrorLost.
  ///
  /// In de, this message translates to:
  /// **'Die Verbindung ist abgebrochen. Starte den Abgleich einfach noch einmal.'**
  String get syncErrorLost;

  /// No description provided for @syncErrorCancelled.
  ///
  /// In de, this message translates to:
  /// **'Das andere Handy hat abgebrochen.'**
  String get syncErrorCancelled;

  /// No description provided for @syncErrorTimeout.
  ///
  /// In de, this message translates to:
  /// **'Das andere Handy hat zu lange nicht geantwortet.'**
  String get syncErrorTimeout;

  /// No description provided for @syncErrorProtocol.
  ///
  /// In de, this message translates to:
  /// **'Die Gegenstelle versteht diesen Abgleich nicht. Haben beide Handys dieselbe Version von neXart cook?'**
  String get syncErrorProtocol;

  /// No description provided for @syncErrorData.
  ///
  /// In de, this message translates to:
  /// **'Die Daten ließen sich nicht zusammenführen. Auf diesem Handy wurde nichts geändert.'**
  String get syncErrorData;

  /// No description provided for @syncErrorFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Abgleich hat nicht geklappt.'**
  String get syncErrorFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
