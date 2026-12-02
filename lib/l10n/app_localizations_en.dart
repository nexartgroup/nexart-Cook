// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupIntro =>
      'A backup is a file with all your data. You decide where it goes: automatically into a folder or through the share menu. neXart cook uploads nothing.';

  @override
  String get backupCreateTitle => 'Create backup';

  @override
  String get backupIncludeImages => 'Include images';

  @override
  String get backupIncludeImagesHint =>
      'Recipe and person photos. Without images the file is much smaller.';

  @override
  String get backupFormat => 'Format';

  @override
  String get backupFormatCompressed => 'Compressed (.json.gz)';

  @override
  String get backupFormatReadable => 'Readable (.json)';

  @override
  String get backupFormatHintCompressed => 'Small file, recommended.';

  @override
  String get backupFormatHintReadable =>
      'Plain text (JSON), readable in any text editor.';

  @override
  String get backupFormatEncryptedNote =>
      'Encrypted backups are always compressed.';

  @override
  String get backupEncrypt => 'Encrypt with a password';

  @override
  String get backupEncryptHint =>
      'AES-256-GCM. The password is never stored anywhere.';

  @override
  String get backupPassword => 'Password';

  @override
  String get backupPasswordRepeat => 'Repeat password';

  @override
  String get backupPasswordShow => 'Show password';

  @override
  String get backupPasswordHide => 'Hide password';

  @override
  String backupPasswordTooShort(int min) {
    return 'The password needs at least $min characters.';
  }

  @override
  String get backupPasswordMismatch => 'The passwords do not match.';

  @override
  String get backupPasswordWarning =>
      'Without the password the backup cannot be restored. Keep it safe – it cannot be reset.';

  @override
  String get backupCreateButton => 'Create and share backup';

  @override
  String get backupCreating => 'Creating backup …';

  @override
  String get backupCreatedTitle => 'Backup created';

  @override
  String backupCreatedFile(String name) {
    return 'File: $name';
  }

  @override
  String backupCreatedSize(String size) {
    return 'Size: $size';
  }

  @override
  String get backupCreatedHint =>
      'Did you close the share menu without saving the file? Then share it again.';

  @override
  String get backupShareAgain => 'Share again';

  @override
  String get backupShareFailed =>
      'The backup was created but could not be handed over through the share menu. Please try again.';

  @override
  String get backupShareSubject => 'neXart cook backup';

  @override
  String backupCountRecipes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipes',
      one: '1 recipe',
    );
    return '$_temp0';
  }

  @override
  String backupCountPersons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String backupCountPlanEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meal plan entries',
      one: '1 meal plan entry',
    );
    return '$_temp0';
  }

  @override
  String backupCountImages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String backupCountShopping(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count manual shopping items',
      one: '1 manual shopping item',
    );
    return '$_temp0';
  }

  @override
  String backupCountPantry(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pantry items',
      one: '1 pantry item',
    );
    return '$_temp0';
  }

  @override
  String get backupRestoreTitle => 'Restore';

  @override
  String get backupRestoreIntro =>
      'Choose a backup file: readable (.json), compressed (.json.gz) or encrypted. The type is detected from the content, not from the file name.';

  @override
  String get backupPickFile => 'Choose backup file';

  @override
  String get backupReading => 'Reading backup …';

  @override
  String get backupPasswordDialogTitle => 'Enter password';

  @override
  String get backupPasswordDialogMessage =>
      'This backup is encrypted. Enter the password it was created with.';

  @override
  String get backupPasswordUnlock => 'Decrypt';

  @override
  String get backupPreviewTitle => 'What the backup contains';

  @override
  String backupPreviewFile(String name) {
    return 'File: $name';
  }

  @override
  String get backupKindJson => 'readable JSON';

  @override
  String get backupKindGzip => 'compressed (GZip)';

  @override
  String get backupKindEncrypted => 'encrypted';

  @override
  String backupPreviewKind(String kind) {
    return 'Detected as: $kind';
  }

  @override
  String get backupReplaceWarningTitle => 'Your current data will be replaced';

  @override
  String get backupReplaceWarning =>
      'All recipes, meal plans, people, shopping lists, pantry items and settings currently in the app are replaced by the contents of this backup. This cannot be undone. Tip: create a backup of the current state first.';

  @override
  String get backupReplaceButton => 'Replace data';

  @override
  String get backupConfirmTitle => 'Replace current data?';

  @override
  String get backupConfirmMessage =>
      'The data in the app will be replaced by the backup. This cannot be undone.';

  @override
  String get backupConfirmButton => 'Replace now';

  @override
  String get backupRestoring => 'Restoring data …';

  @override
  String get backupRestoreDoneTitle => 'Restore complete';

  @override
  String get backupRestoreDoneMessage =>
      'Your data has been loaded from the backup.';

  @override
  String get backupRestoreDoneSnack => 'Backup restored.';

  @override
  String get backupUnchanged => 'Your existing data is unchanged.';

  @override
  String get backupReloadFailed =>
      'The data was restored but could not be reloaded. Please restart the app.';

  @override
  String get backupReadFailedTitle => 'The backup could not be read';

  @override
  String get backupCreateFailedTitle => 'The backup could not be created';

  @override
  String get backupRestoreFailedTitle => 'Restore failed';

  @override
  String get autoBackupTitle => 'Automatic backup';

  @override
  String get autoBackupIntro =>
      'When you open or leave the app, it saves a backup into a folder on this phone if something changed. The last 7 backups are kept. They are not encrypted.';

  @override
  String get autoBackupEnable => 'Back up automatically';

  @override
  String get autoBackupDaily => 'Daily';

  @override
  String get autoBackupWeekly => 'Weekly';

  @override
  String get autoBackupFolder => 'Folder for backups';

  @override
  String get autoBackupNoFolder => 'No folder yet';

  @override
  String get autoBackupChangeFolder => 'Change';

  @override
  String get autoBackupNow => 'Back up now';

  @override
  String get autoBackupNever => 'Nothing saved yet.';

  @override
  String autoBackupLast(String time) {
    return 'Last saved: $time';
  }

  @override
  String get autoBackupSaved => 'Backup saved.';

  @override
  String get autoBackupUnchanged => 'Nothing changed since the last backup.';

  @override
  String get autoBackupFolderGone =>
      'The folder is no longer accessible. Choose it again.';

  @override
  String get autoBackupFailed =>
      'The last backup failed. Check free space and the folder.';

  @override
  String get autoBackupPickFailed => 'The folder picker is not available.';

  @override
  String get autoBackupExisting => 'Backups in the folder';

  @override
  String get autoBackupRestore => 'Restore';

  @override
  String autoBackupRestoreTitle(String time) {
    return 'Restore the state from $time?';
  }

  @override
  String get autoBackupRestoreNote =>
      'All data in the app is replaced by this state. The current state is saved first, so you can go back.';

  @override
  String get autoBackupSafetyFailed =>
      'The current state could not be saved. Nothing was changed.';

  @override
  String get bringSendButton => 'Send to Bring!';

  @override
  String get bringConnectTitle => 'Connect to Bring!';

  @override
  String get bringConnectIntro =>
      'Sign in with your Bring! account. Email and password go only to Bring! (api.getbring.com).';

  @override
  String get bringConnectGoogleHint =>
      'If you created your account with Google or Apple, first set a password in the Bring! app.';

  @override
  String get bringEmailLabel => 'Email';

  @override
  String get bringPasswordLabel => 'Password';

  @override
  String get bringShowPassword => 'Show password';

  @override
  String get bringHidePassword => 'Hide password';

  @override
  String get bringFieldRequired => 'Please fill this in.';

  @override
  String get bringConnectAction => 'Sign in';

  @override
  String get bringConnecting => 'Signing in …';

  @override
  String get bringListsTitle => 'Choose a Bring! list';

  @override
  String get bringListsHint => 'neXart cook adds the items to this list.';

  @override
  String get bringListsLoading => 'Loading lists …';

  @override
  String get bringListsEmpty =>
      'No list was found in your Bring! account. Create a list in the Bring! app.';

  @override
  String bringSending(String list) {
    return 'Sending to Bring! (“$list”) …';
  }

  @override
  String bringSent(int count, String list) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0 sent to Bring! (“$list”).';
  }

  @override
  String get bringSendFailedTitle => 'Sending to Bring! failed';

  @override
  String get bringShareInstead => 'Share instead';

  @override
  String get bringErrorInvalidCredentials =>
      'Email or password is wrong. Check both in the Bring! app.';

  @override
  String get bringErrorInvalidEmail => 'The email address is not valid.';

  @override
  String get bringErrorAuthExpired =>
      'Your Bring! sign-in has expired. Please sign in again.';

  @override
  String get bringErrorOffline =>
      'No internet connection. Bring! can only be reached online.';

  @override
  String get bringErrorTimeout =>
      'Bring! is not responding. Please try again later.';

  @override
  String get bringErrorSecure =>
      'The secure connection to Bring! failed. Check your device date and time and the network.';

  @override
  String get bringErrorRateLimited =>
      'Too many requests to Bring!. Wait a moment and try again.';

  @override
  String get bringErrorServer =>
      'Bring! is having a problem right now. Please try again later.';

  @override
  String get bringErrorUnexpected =>
      'Bring! did not accept the request. Bring! may have changed its interface. You can send the list through the share menu instead.';

  @override
  String bringErrorUnexpectedCode(int code) {
    return 'Bring! did not accept the request (error code $code). Bring! may have changed its interface. You can send the list through the share menu instead.';
  }

  @override
  String get bringSettingsTitle => 'Bring!';

  @override
  String get bringSettingsIntro =>
      'Send your shopping list into a Bring! list with one tap. You sign in once with your Bring! account and the connection then stays. Bring! is only contacted when you ask for it.';

  @override
  String bringSettingsConnectedAs(String email) {
    return 'Connected as $email';
  }

  @override
  String bringSettingsList(String list) {
    return 'List: $list';
  }

  @override
  String get bringSettingsNoList => 'No list chosen yet.';

  @override
  String get bringSettingsConnect => 'Connect to Bring!';

  @override
  String get bringSettingsChooseList => 'Choose list';

  @override
  String get bringSettingsDisconnect => 'Sign out';

  @override
  String get bringDisconnectTitle => 'Sign out of Bring!?';

  @override
  String get bringDisconnectMessage =>
      'The account is removed from this device. Your Bring! lists stay unchanged.';

  @override
  String get bringDisconnected => 'Signed out of Bring!.';

  @override
  String get bringRememberLabel => 'Stay connected';

  @override
  String get bringRememberHint =>
      'The password is stored encrypted on this device (not in backups) so the connection never drops. You can remove it any time in the settings.';

  @override
  String get bringChangeListShort => 'Change list';

  @override
  String get bringSettingsPasswordStored =>
      'Stay connected: the password is stored encrypted on this device.';

  @override
  String get bringSettingsPasswordNotStored =>
      'The password is not stored. If the sign-in ever expires, you have to sign in again.';

  @override
  String get bringSettingsForgetPassword => 'Remove password';

  @override
  String get bringPasswordForgotten =>
      'Password removed. The connection stays until Bring! ends the sign-in.';

  @override
  String get bringCompareMenu => 'Compare with Bring!';

  @override
  String get bringCompareButton => 'Compare';

  @override
  String get bringCompareTitle => 'Bring! comparison';

  @override
  String bringCompareList(String list) {
    return 'Bring! list “$list”';
  }

  @override
  String get bringCompareSynced => 'Both lists match.';

  @override
  String bringCompareMissing(int count) {
    return 'Missing in Bring! ($count)';
  }

  @override
  String get bringCompareSend => 'Send to Bring!';

  @override
  String bringCompareDone(int count) {
    return 'Already done in Bring! ($count)';
  }

  @override
  String get bringCompareCheck => 'Tick off here';

  @override
  String bringCompareOnly(int count) {
    return 'Only in Bring! ($count)';
  }

  @override
  String get bringCompareTake => 'Add to my list';

  @override
  String bringCompareBoth(int count) {
    return 'On both lists ($count)';
  }

  @override
  String bringCompareChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items ticked off.',
      one: '1 item ticked off.',
    );
    return '$_temp0';
  }

  @override
  String bringCompareTaken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items added.',
      one: '1 item added.',
    );
    return '$_temp0';
  }

  @override
  String get appName => 'neXart cook';

  @override
  String get navRecipes => 'Recipes';

  @override
  String get navPlan => 'Week plan';

  @override
  String get navShopping => 'Shopping';

  @override
  String get navHousehold => 'Household';

  @override
  String get navSettings => 'Settings';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionClose => 'Close';

  @override
  String get actionOk => 'OK';

  @override
  String get actionBack => 'Back';

  @override
  String get actionNext => 'Next';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionDone => 'Done';

  @override
  String get actionRetry => 'Try again';

  @override
  String get actionShare => 'Share';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionSearch => 'Search';

  @override
  String get actionRemove => 'Remove';

  @override
  String get actionApply => 'Apply';

  @override
  String get actionReset => 'Reset';

  @override
  String get actionCopy => 'Copy';

  @override
  String get actionOpen => 'Open';

  @override
  String get actionImport => 'Import';

  @override
  String get actionExport => 'Export';

  @override
  String get actionConfirm => 'Confirm';

  @override
  String get actionYes => 'Yes';

  @override
  String get actionNo => 'No';

  @override
  String get actionSelect => 'Select';

  @override
  String get actionMore => 'More';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionPaste => 'Paste';

  @override
  String get actionDiscard => 'Discard';

  @override
  String get commonLoading => 'Loading …';

  @override
  String get commonOptional => 'optional';

  @override
  String get commonNone => 'None';

  @override
  String get commonAll => 'All';

  @override
  String get commonToday => 'Today';

  @override
  String get commonTomorrow => 'Tomorrow';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String get commonUnsavedChangesTitle => 'Discard changes?';

  @override
  String get commonUnsavedChangesMessage =>
      'You have unsaved changes. If you leave this page, they will be lost.';

  @override
  String get commonKeepEditing => 'Keep editing';

  @override
  String get commonDiscardChanges => 'Discard';

  @override
  String get commonSavedSnack => 'Saved.';

  @override
  String get commonDeletedSnack => 'Deleted.';

  @override
  String get commonCopiedSnack => 'Copied to clipboard.';

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String durationClock(String time) {
    return '$time';
  }

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorStorage =>
      'The data could not be saved. Please check your free storage and try again.';

  @override
  String get errorStorageFull =>
      'Your device storage is full. Please free up some space and try again.';

  @override
  String get errorDatabaseTooNew =>
      'The stored data comes from a newer version of neXart cook. Please update the app.';

  @override
  String get errorDatabaseOpen =>
      'The data could not be opened. Restart the app. If the problem persists, restore a backup.';

  @override
  String get errorImage =>
      'The image could not be processed. Please choose a different image.';

  @override
  String get errorFileRead => 'The file could not be read.';

  @override
  String get errorFileTooLarge => 'The file is too large.';

  @override
  String get errorBackupUnreadable =>
      'The backup file is damaged or incomplete and cannot be read.';

  @override
  String get errorBackupNotABackup => 'This file is not a neXart cook backup.';

  @override
  String get errorBackupUnsupportedVersion =>
      'This backup comes from an unsupported version. Please update the app.';

  @override
  String get errorBackupPasswordRequired =>
      'This backup is encrypted. Please enter the password.';

  @override
  String get errorBackupWrongPassword =>
      'The password is wrong, or the backup has been modified.';

  @override
  String get errorBackupInvalidData =>
      'The backup contains invalid or inconsistent data. Nothing was changed.';

  @override
  String get errorExchangeUnreadable => 'The recipe file cannot be read.';

  @override
  String get errorExchangeNotARecipeFile =>
      'This file does not contain neXart cook recipes.';

  @override
  String get errorExchangeUnsupportedVersion =>
      'This recipe file comes from an unsupported version.';

  @override
  String get errorExchangeEncrypted =>
      'Encrypted files are only supported for backups. Please import them under Settings > Backup.';

  @override
  String get errorWebOffline =>
      'No internet connection. You can paste the recipe as text or enter it manually instead.';

  @override
  String get errorWebTimeout =>
      'The website is not responding. Please try again later.';

  @override
  String get errorWebInvalidUrl => 'That is not a valid web address.';

  @override
  String errorWebHttp(int code) {
    return 'The website could not be loaded (error $code).';
  }

  @override
  String get errorWebTooLarge => 'The website is too large to import.';

  @override
  String get errorWebNotHtml => 'There is no web page at this address.';

  @override
  String get errorWebSecure => 'The secure connection to the website failed.';

  @override
  String get errorPdfEncrypted =>
      'This PDF is password protected and cannot be read.';

  @override
  String get errorPdfNoText =>
      'No text was found in this PDF. It probably consists of images only. Take a photo of the recipe instead.';

  @override
  String get errorPdfInvalid => 'This file is not a readable PDF.';

  @override
  String get errorOcrUnavailable =>
      'Text recognition is not available on this device.';

  @override
  String get errorOcrFailed =>
      'Text recognition failed. Please try again with a sharper photo.';

  @override
  String get errorOcrNoText => 'No text was recognized in the photo.';

  @override
  String get errorImportEmpty => 'No text to import was found.';

  @override
  String get errorRecipeInvalid =>
      'The recipe contains errors and cannot be saved like this.';

  @override
  String get shellResumeCooking => 'Resume cooking';

  @override
  String shellResumeCookingSubtitle(String recipe, int step, int total) {
    return '$recipe · step $step of $total';
  }

  @override
  String get shellStartupError => 'neXart cook could not be started.';

  @override
  String get semanticsTimerTape => 'Tape decoration';

  @override
  String get navHome => 'Home';

  @override
  String get navMore => 'More';

  @override
  String get cookingScreenLabel => 'Cooking mode';

  @override
  String cookingStepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get cookingProgressLabel => 'Cooking progress';

  @override
  String cookingProgressValue(int percent) {
    return '$percent%';
  }

  @override
  String get cookingMinimize => 'Minimize – cooking continues';

  @override
  String get cookingMenuTooltip => 'Cooking mode menu';

  @override
  String get cookingMenuServings => 'Change servings';

  @override
  String get cookingMenuPause => 'Pause cooking';

  @override
  String get cookingMenuResume => 'Resume cooking';

  @override
  String get cookingMenuOverview => 'Step overview';

  @override
  String get cookingMenuCancel => 'End cooking';

  @override
  String get cookingQuickTapHint => 'Tap for the next step';

  @override
  String get cookingNextStepSemantics => 'Go to the next step';

  @override
  String get cookingLastStepHint => 'Last step – tap “Done” below to finish.';

  @override
  String get cookingIngredientsTitle => 'Ingredients for this step';

  @override
  String get cookingTimerTitle => 'Timer';

  @override
  String get cookingTimerStart => 'Start timer';

  @override
  String get cookingTimerPause => 'Pause';

  @override
  String get cookingTimerResume => 'Resume';

  @override
  String get cookingTimerReset => 'Reset';

  @override
  String get cookingTimerPlusMinute => '+1 min';

  @override
  String get cookingTimerPlusMinuteSemantics => 'Add one minute';

  @override
  String get cookingTimerRestart => 'Restart';

  @override
  String get cookingTimerStatusIdle => 'Ready';

  @override
  String get cookingTimerStatusRunning => 'Running';

  @override
  String get cookingTimerStatusPaused => 'Paused';

  @override
  String get cookingTimerStatusFinished => 'Time is up';

  @override
  String get cookingTimerExpiredConfirm => 'Time is up – confirm';

  @override
  String cookingTimerRemaining(String time) {
    return 'Time left $time';
  }

  @override
  String get cookingTimerBarLabel => 'Other timers';

  @override
  String cookingTimerChipStep(int step) {
    return 'Step $step';
  }

  @override
  String cookingTimerChipJump(int step) {
    return 'Jump to step $step';
  }

  @override
  String get cookingPausedLabel => 'Paused';

  @override
  String get cookingPausedTitle => 'Cooking paused';

  @override
  String get cookingPausedMessage =>
      'Running timers stand still until you resume.';

  @override
  String get cookingAlertTitle => 'Timer finished!';

  @override
  String cookingAlertMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more timers are waiting for confirmation',
      one: '1 more timer is waiting for confirmation',
    );
    return '$_temp0';
  }

  @override
  String cookingAlertSemantics(int step, String text) {
    return 'Timer finished. Step $step: $text';
  }

  @override
  String get cookingOverviewTitle => 'Steps';

  @override
  String get cookingOverviewDone => 'Done';

  @override
  String get cookingOverviewCurrent => 'Current step';

  @override
  String get cookingOverviewUpcoming => 'Still to do';

  @override
  String cookingOverviewTimerIdle(String duration) {
    return 'Timer $duration';
  }

  @override
  String cookingOverviewTimerRunning(String time) {
    return 'Timer running · $time';
  }

  @override
  String cookingOverviewTimerPaused(String time) {
    return 'Timer paused · $time';
  }

  @override
  String get cookingOverviewTimerFinished => 'Timer finished';

  @override
  String get cookingServingsTitle => 'Adjust amount';

  @override
  String get cookingServingsQuestion => 'How much do you want to cook?';

  @override
  String cookingServingsRecipeYield(String amount) {
    return 'The recipe makes $amount.';
  }

  @override
  String get cookingServingsLess => 'Less';

  @override
  String get cookingServingsMore => 'More';

  @override
  String cookingServingsCurrent(String amount) {
    return 'Amount: $amount';
  }

  @override
  String get cookingStartTitle => 'Start cooking';

  @override
  String get cookingStartConfirm => 'Start cooking';

  @override
  String get cookingNoStepsTitle => 'No preparation steps';

  @override
  String cookingNoStepsMessage(String recipe) {
    return '“$recipe” has no steps yet. Add the preparation to the recipe first, then you can cook step by step.';
  }

  @override
  String get cookingRunningTitle => 'You are already cooking';

  @override
  String cookingRunningMessage(
    String current,
    int step,
    int total,
    String recipe,
  ) {
    return 'You are cooking “$current” right now (step $step of $total). If you start “$recipe” instead, the progress and timers of the running session are lost.';
  }

  @override
  String get cookingRunningContinue => 'Continue current';

  @override
  String get cookingRunningRestart => 'Discard and start new';

  @override
  String get cookingCancelTitle => 'End cooking?';

  @override
  String cookingCancelMessage(String recipe) {
    return 'Progress and all timers of “$recipe” are discarded. The recipe is not marked as cooked.';
  }

  @override
  String get cookingCancelConfirm => 'End';

  @override
  String get cookingFinishTitle => 'Enjoy your meal!';

  @override
  String cookingFinishMessage(String recipe) {
    return '“$recipe” is done and has been marked as cooked.';
  }

  @override
  String get cookingFinishBack => 'Back to the app';

  @override
  String cookingPantryUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ingredients',
      one: '1 ingredient',
    );
    return 'Pantry updated: $_temp0 deducted.';
  }

  @override
  String get cookingPantryUndo => 'Restore pantry';

  @override
  String get cookingPantryRestored => 'Pantry restored.';

  @override
  String get cookingVoiceOn => 'Turn on voice control';

  @override
  String get cookingVoiceOff => 'Turn off voice control';

  @override
  String get cookingVoiceHint => 'Say “next”, “back” or “start timer”';

  @override
  String cookingVoiceHeard(String command) {
    return 'Heard: $command';
  }

  @override
  String get cookingVoiceNext => 'Next';

  @override
  String get cookingVoiceBack => 'Back';

  @override
  String get cookingVoiceStartTimer => 'Start timer';

  @override
  String get cookingVoicePauseTimer => 'Pause timer';

  @override
  String get cookingVoiceResumeTimer => 'Resume timer';

  @override
  String get cookingVoiceAddMinute => 'One more minute';

  @override
  String get cookingVoiceStopAlarm => 'Alarm off';

  @override
  String get cookingVoiceUnsupported =>
      'This phone has no speech recognition that works without the internet.';

  @override
  String get cookingVoicePermission =>
      'Voice control needs the microphone. Allow it in the app\'s Android settings.';

  @override
  String get cookingVoiceLanguage =>
      'The language pack is missing. Confirm the download Android offers, then turn voice control on again.';

  @override
  String get cookingVoiceFailed =>
      'Speech recognition stopped. You can turn it on again.';

  @override
  String get editorTitleNew => 'New recipe';

  @override
  String get editorTitleEdit => 'Edit recipe';

  @override
  String get editorSectionBasics => 'Basics';

  @override
  String get editorName => 'Name';

  @override
  String get editorNameRequired => 'Please enter a name.';

  @override
  String get editorDescription => 'Description (optional)';

  @override
  String get editorSource => 'Source (optional)';

  @override
  String get editorSourceHint => 'e.g. Grandma’s cookbook or web address';

  @override
  String get editorImage => 'Image';

  @override
  String get editorImageNone => 'No image yet';

  @override
  String get editorImagePreview => 'Recipe image';

  @override
  String get editorImageCamera => 'Camera';

  @override
  String get editorImageGallery => 'Gallery';

  @override
  String get editorImageFile => 'File';

  @override
  String get editorImageRemove => 'Remove image';

  @override
  String get editorSectionYield => 'Amount and time';

  @override
  String get editorYieldAmount => 'Amount';

  @override
  String get editorYieldUnit => 'Unit';

  @override
  String get editorYieldHelp =>
      'What the recipe makes, e.g. frozen pizza: 2 pieces.';

  @override
  String get editorYieldInvalid => 'Please enter an amount greater than 0.';

  @override
  String get editorScaling => 'Scaling';

  @override
  String get editorDuration => 'Time in minutes (optional)';

  @override
  String editorDurationDerived(String duration) {
    return 'Leave empty to use the sum of the timers: $duration.';
  }

  @override
  String get editorDurationNoTimers =>
      'Leave empty: without timers in the steps no time is shown.';

  @override
  String get editorTags => 'Tags';

  @override
  String get editorTagInput => 'Add a tag';

  @override
  String get editorTagAdd => 'Add tag';

  @override
  String editorTagRemove(String tag) {
    return 'Remove tag $tag';
  }

  @override
  String get editorTagSuggestions => 'Existing tags';

  @override
  String get editorDiets => 'Diets';

  @override
  String get editorDietsHelp => 'Which diets does this recipe meet?';

  @override
  String get editorNotes => 'Notes (optional)';

  @override
  String get editorIngredients => 'Ingredients';

  @override
  String editorIngredientNumber(int number) {
    return 'Ingredient $number';
  }

  @override
  String get editorIngredientUnnamed => 'Unnamed ingredient';

  @override
  String get editorIngredientName => 'Ingredient name';

  @override
  String get editorIngredientAmount => 'Amount';

  @override
  String get editorIngredientUnit => 'Unit';

  @override
  String get editorIngredientCategory => 'Category';

  @override
  String get editorIngredientNote => 'Note (optional)';

  @override
  String get editorIngredientAdd => 'Add ingredient';

  @override
  String get editorIngredientsEmpty => 'No ingredients yet. Add the first one.';

  @override
  String get editorIngredientDelete => 'Delete ingredient';

  @override
  String editorIngredientDeleted(String name) {
    return 'Ingredient “$name” deleted.';
  }

  @override
  String get editorMissingAmount =>
      'Check amount: no amount was detected during import.';

  @override
  String editorRowActions(String label) {
    return 'Actions for $label';
  }

  @override
  String get editorMoveUp => 'Move up';

  @override
  String get editorMoveDown => 'Move down';

  @override
  String get editorConversion => 'Conversion (optional)';

  @override
  String get editorConversionHelp =>
      'Only needed if steps use a different unit than the ingredient list, e.g. 1 clove = 5 g.';

  @override
  String get editorConversionUnit => '1 unit equals';

  @override
  String get editorConversionGrams => 'Grams';

  @override
  String get editorConversionAdd => 'Add conversion';

  @override
  String get editorConversionRemove => 'Remove conversion';

  @override
  String get editorSteps => 'Preparation steps';

  @override
  String editorStepNumber(int number) {
    return 'Step $number';
  }

  @override
  String get editorStepText => 'What needs to be done?';

  @override
  String get editorStepTimer => 'Timer (optional)';

  @override
  String get editorStepMinutes => 'Min.';

  @override
  String get editorStepSeconds => 'Sec.';

  @override
  String get editorStepAdd => 'Add step';

  @override
  String get editorStepsEmpty => 'No steps yet. Add the first one.';

  @override
  String get editorStepDelete => 'Delete step';

  @override
  String get editorStepDeleted => 'Step deleted.';

  @override
  String get editorStepIngredients => 'Ingredients in this step';

  @override
  String get editorStepIngredientsEmpty => 'No ingredients in this step.';

  @override
  String get editorStepAddIngredient => 'Add ingredient from the recipe';

  @override
  String get editorStepPickTitle => 'Choose ingredient';

  @override
  String get editorStepPickHint =>
      'Only the ingredients of this recipe can be chosen.';

  @override
  String editorStepPickOpen(String quantity) {
    return '$quantity still open';
  }

  @override
  String get editorStepPickDone => 'fully used';

  @override
  String get editorStepPickAllAdded =>
      'All ingredients of the recipe are already in this step.';

  @override
  String get editorStepNeedIngredients =>
      'Add ingredients first so you can assign them to steps.';

  @override
  String editorUseRemove(String name) {
    return 'Remove $name from this step';
  }

  @override
  String get editorUseAmount => 'Amount';

  @override
  String get editorUseUnit => 'Unit';

  @override
  String get editorConsumptionTitle => 'Ingredient usage';

  @override
  String get editorConsumptionIntro =>
      'Every ingredient should be used up exactly once across the steps. Here you see live how it currently looks.';

  @override
  String get editorConsumptionNoIngredients =>
      'Add ingredients to check the usage.';

  @override
  String get editorConsumptionExact => 'Fully used';

  @override
  String get editorConsumptionUnder => 'Too little used';

  @override
  String get editorConsumptionOver => 'Too much used';

  @override
  String get editorConsumptionUnused => 'Not used';

  @override
  String editorConsumptionAmounts(String planned, String actual) {
    return 'Required $planned · Used $actual';
  }

  @override
  String get editorConsumptionAllOk => 'All ingredients are fully used up.';

  @override
  String get editorConsumptionBlocked => 'These errors prevent saving:';

  @override
  String get editorConsumptionWarnings =>
      'You can still save the recipe. Ingredients that are not or only partly used lead to differences in stock and shopping list.';

  @override
  String get editorAutoAssign => 'Assign automatically';

  @override
  String get editorAutoAssignHelp =>
      'Assigns amounts that are not used yet to suitable steps. You can change everything afterwards.';

  @override
  String get editorAutoAssignDone =>
      'Assignment suggested. Please check the steps.';

  @override
  String get editorAutoAssignNothing => 'There is nothing to assign.';

  @override
  String get editorAutoAssignNeedSteps => 'Add steps first.';

  @override
  String editorStatusErrors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count errors',
      one: '1 error',
    );
    return '$_temp0';
  }

  @override
  String editorStatusWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hints',
      one: '1 hint',
    );
    return '$_temp0';
  }

  @override
  String get editorStatusOk => 'All good';

  @override
  String get editorStatusShow => 'Jump to ingredient usage';

  @override
  String editorSaveBlocked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Cannot save: please fix the $count errors first.',
      one: 'Cannot save: please fix the error first.',
    );
    return '$_temp0';
  }

  @override
  String editorSaved(String name) {
    return 'Recipe “$name” saved.';
  }

  @override
  String get editorImportTitle => 'Please check';

  @override
  String get editorImportIntro =>
      'This recipe was detected automatically. Check the details before saving.';

  @override
  String get editorImportTitleNotFound =>
      'The recipe name was not detected. Please enter it.';

  @override
  String get editorImportNoIngredients =>
      'No ingredients were detected. Please add them.';

  @override
  String get editorImportNoSteps =>
      'No preparation steps were detected. Please add them.';

  @override
  String get editorImportYieldNotFound =>
      'The amount was not detected. 2 portions were assumed, please check.';

  @override
  String editorImportAmountMissing(String name) {
    return 'No amount was detected for “$name”. Please enter it.';
  }

  @override
  String get editorImportTruncated =>
      'The text was very long and was shortened. Check that nothing is missing.';

  @override
  String get editorImportPartial =>
      'The recipe could only be detected partly. Please check all details carefully.';

  @override
  String get editorIssueMissingName => 'The recipe needs a name.';

  @override
  String get editorIssueInvalidYield =>
      'The recipe amount must be greater than 0 and have a valid unit.';

  @override
  String get editorIssueIngredientMissingName => 'An ingredient has no name.';

  @override
  String editorIssueIngredientInvalidAmount(String name) {
    return '“$name” needs an amount greater than 0.';
  }

  @override
  String editorIssueIngredientInvalidUnit(String name) {
    return '“$name” has no valid unit.';
  }

  @override
  String editorIssueDuplicateIngredient(String name) {
    return 'The ingredient “$name” exists twice. Please delete it and add it again.';
  }

  @override
  String editorIssueStepEmptyText(int step) {
    return 'Step $step has no text.';
  }

  @override
  String editorIssueStepInvalidTimer(int step) {
    return 'The timer in step $step must last longer than 0 seconds.';
  }

  @override
  String editorIssueStepUnknownIngredient(int step) {
    return 'Step $step uses an ingredient that is not part of the recipe.';
  }

  @override
  String editorIssueStepInvalidUseAmount(int step, String name) {
    return 'Step $step: “$name” needs a valid amount.';
  }

  @override
  String editorIssueStepInvalidUseUnit(int step, String name) {
    return 'Step $step: the unit of “$name” is invalid.';
  }

  @override
  String editorIssueStepIncompatibleUnit(
    int step,
    String name,
    String expected,
    String actual,
  ) {
    return 'Step $step: “$name” is listed as $expected. $actual cannot be matched with that. Choose a suitable unit or add a conversion to the ingredient.';
  }

  @override
  String editorIssueOverused(String name, String actual, String expected) {
    return '“$name”: the steps use $actual, but the recipe only lists $expected.';
  }

  @override
  String editorIssueUnderused(String name, String expected, String actual) {
    return '“$name”: of $expected, the steps only use $actual so far.';
  }

  @override
  String editorIssueUnused(String name) {
    return '“$name” is not used in any step.';
  }

  @override
  String get editorFieldRequired => 'Required';

  @override
  String get editorAmountInvalid => 'Enter a number above 0';

  @override
  String get editorIngredientDetails => 'Category, note, conversion';

  @override
  String get editorDurationSuffix => 'min';

  @override
  String get homeToday => 'Today';

  @override
  String get homeNextMeal => 'Up next';

  @override
  String homeNextMealWhen(String day, String slot) {
    return '$day, $slot';
  }

  @override
  String get homeNothingPlannedToday => 'Nothing is planned for today yet.';

  @override
  String get homePlanMeal => 'Plan a meal';

  @override
  String get homeSlotEmpty => 'Nothing planned';

  @override
  String get homeCook => 'Cook';

  @override
  String homeEntryLine(String recipe, String quantity) {
    return '$recipe · $quantity';
  }

  @override
  String homeWeekTitle(int week) {
    return 'Week $week';
  }

  @override
  String homeWeekProgress(int planned, int total) {
    return '$planned of $total meals planned';
  }

  @override
  String homeDaySemantics(String day, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meals planned',
      one: 'one meal planned',
      zero: 'nothing planned',
    );
    return '$day: $_temp0';
  }

  @override
  String get homeShoppingTitle => 'Shopping';

  @override
  String homeShoppingOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items open',
      one: '1 item open',
      zero: 'All done',
    );
    return '$_temp0';
  }

  @override
  String get homeShoppingEmpty =>
      'The list is empty. It builds itself as soon as you plan meals.';

  @override
  String get homeShoppingOpenList => 'Open shopping list';

  @override
  String get homeRecentTitle => 'Recently cooked';

  @override
  String get homeRecentEmpty => 'Recipes you have cooked will show up here.';

  @override
  String get homeCookingNow => 'You are cooking';

  @override
  String get homeCookingAlert => 'A timer has finished';

  @override
  String get homeQuickActions => 'Quick start';

  @override
  String get homeAddRecipe => 'Add a recipe';

  @override
  String get homeImportRecipe => 'Import a recipe';

  @override
  String get homeFirstRunTitle => 'Welcome to neXart cook';

  @override
  String get homeFirstRunMessage =>
      'Create your first recipe or import one from text, PDF, a web link or a photo. Then plan your week and cook step by step.';

  @override
  String get homeFirstRunButton => 'Create first recipe';

  @override
  String get moreTitle => 'More';

  @override
  String get moreHousehold => 'Household and people';

  @override
  String get moreHouseholdSubtitle =>
      'Who eats along, and what must stay off the plate?';

  @override
  String get morePantry => 'Pantry';

  @override
  String get morePantrySubtitle => 'What you already have at home';

  @override
  String get moreImport => 'Import a recipe';

  @override
  String get moreImportSubtitle =>
      'From text, PDF, web link, photo, product or recipe file';

  @override
  String get moreSettings => 'Settings';

  @override
  String get moreSettingsSubtitle => 'Theme, language and cooking mode';

  @override
  String get moreBackup => 'Backup and restore';

  @override
  String get moreBackupSubtitle =>
      'Save and restore your data, exchange recipes';

  @override
  String get moreAbout => 'About neXart cook';

  @override
  String get moreAboutSubtitle => 'Version and licenses';

  @override
  String get moreAboutLegalese =>
      'neXart cook works offline. Your data stays on this device. It only goes online when you ask it to: when importing from a web page and when sending the shopping list to Bring!.';

  @override
  String get homeHeroCommand => 'cat week.md';

  @override
  String get homeHeroPlan => 'Plan';

  @override
  String get homeHeroShop => 'Shop';

  @override
  String get homeStatMeals => 'Meals';

  @override
  String get homeStatShopping => 'Shopping';

  @override
  String get homeStatPantry => 'Pantry';

  @override
  String homeStatOpen(int count) {
    return '$count open';
  }

  @override
  String get homeSectionPlan => 'Planning';

  @override
  String get homeThemeToLight => 'Light theme';

  @override
  String get homeThemeToDark => 'Dark theme';

  @override
  String get homeSlotsLegend => 'Bars: breakfast, lunch, dinner';

  @override
  String homeExpiring(String names) {
    return 'Check your pantry: $names';
  }

  @override
  String get householdNameLabel => 'Household name';

  @override
  String get householdRenameTooltip => 'Rename household';

  @override
  String get householdRenameTitle => 'Rename household';

  @override
  String get householdNameRequired => 'Please enter a name.';

  @override
  String get householdPersonsTitle => 'People';

  @override
  String get householdAddPerson => 'Add person';

  @override
  String get householdEditPerson => 'Edit person';

  @override
  String get householdEmptyTitle => 'Add the people who eat with you';

  @override
  String get householdEmptyMessage =>
      'With people you can assign meals, even different recipes for different people at the same table.';

  @override
  String get householdPersonName => 'Name';

  @override
  String get householdPersonNameRequired => 'Please enter a name.';

  @override
  String get householdPhotoTitle => 'Photo';

  @override
  String get householdPhotoCamera => 'Camera';

  @override
  String get householdPhotoGallery => 'Gallery';

  @override
  String get householdPhotoRemove => 'Remove photo';

  @override
  String get householdDietsTitle => 'Diet';

  @override
  String get householdDietsHelp => 'You can choose several.';

  @override
  String get householdRestrictionsTitle => 'Restrictions';

  @override
  String get householdRestrictionsHelp =>
      'For example allergies or ingredients someone does not eat.';

  @override
  String get householdRestrictionsHint => 'e.g. peanuts';

  @override
  String get householdRestrictionAdd => 'Add restriction';

  @override
  String get householdTagsTitle => 'Tags';

  @override
  String get householdTagsHint => 'e.g. parents';

  @override
  String get householdTagAdd => 'Add tag';

  @override
  String householdChipRemove(String label) {
    return 'Remove “$label”';
  }

  @override
  String get householdActiveTitle => 'Active';

  @override
  String get householdActiveHelp =>
      'Active people are preselected for new meals.';

  @override
  String get householdStatusActive => 'Active';

  @override
  String get householdStatusInactive => 'Inactive';

  @override
  String householdActiveSwitchLabel(String name) {
    return '$name active';
  }

  @override
  String householdPersonSemantics(String name, String status) {
    return '$name, $status';
  }

  @override
  String get householdPersonEditHint => 'Tap to edit this person';

  @override
  String get householdNoDetails => 'No details';

  @override
  String get householdDeletePerson => 'Delete person';

  @override
  String householdDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String householdDeleteMessage(String name) {
    return '$name will also be removed from all planned meals. The meals and recipes themselves are kept.';
  }

  @override
  String householdDeletedSnack(String name) {
    return '$name was deleted.';
  }

  @override
  String get householdSaveFailed => 'The person could not be saved.';

  @override
  String get importTitle => 'Add recipe';

  @override
  String get importHubIntro =>
      'How would you like to capture your recipe? Whichever way you choose, you review and edit the result before anything is saved.';

  @override
  String get importTextTitle => 'Paste text';

  @override
  String get importTextSubtitle =>
      'Type the recipe text or paste it from the clipboard.';

  @override
  String get importPdfTitle => 'PDF file';

  @override
  String get importPdfSubtitle =>
      'Read a recipe from a PDF file that contains text.';

  @override
  String get importWebTitle => 'Web link';

  @override
  String get importWebSubtitle =>
      'Load a recipe page from the internet. This way needs a connection.';

  @override
  String get importPhotoTitle => 'Photo';

  @override
  String get importPhotoSubtitle =>
      'Take a photo of a recipe or pick an image from the gallery.';

  @override
  String get importPhotoUnavailableShort =>
      'Not available: this device has no text recognition. Use text, PDF or manual entry instead.';

  @override
  String get importManualTitle => 'Prefer typing it yourself?';

  @override
  String get importManualMessage => 'You can also enter any recipe manually.';

  @override
  String get importManualButton => 'Enter recipe manually';

  @override
  String get importAsText => 'Paste as text';

  @override
  String get importCancelled => 'Import cancelled.';

  @override
  String get importProgressNote =>
      'This may take a moment. You can cancel at any time.';

  @override
  String get importProgressText => 'Reading text …';

  @override
  String get importProgressPdf => 'Reading PDF …';

  @override
  String get importProgressWeb => 'Loading web page …';

  @override
  String get importProgressPhoto => 'Recognizing text in the photo …';

  @override
  String get importNothingFound =>
      'No recipe was recognized. Check the source or enter the recipe manually.';

  @override
  String get importTextScreenTitle => 'Paste text';

  @override
  String get importTextIntro =>
      'Paste the text of a recipe, for example from a message, a note or a web page. Name, ingredients, amounts, steps and times are detected automatically. You review everything before it is saved.';

  @override
  String get importTextFieldLabel => 'Recipe text';

  @override
  String get importTextFieldHint => 'Paste or type the recipe here …';

  @override
  String get importPasteClipboard => 'Paste from clipboard';

  @override
  String get importClipboardEmpty => 'The clipboard contains no text.';

  @override
  String get importTextAnalyze => 'Recognize recipe';

  @override
  String importSourceLine(String source) {
    return 'Source: $source';
  }

  @override
  String get importFormatTitle => 'How the app recognizes your recipe';

  @override
  String get importFormatBody =>
      'The first line is the recipe name. Ingredients go one per line under “Ingredients”, the steps under “Directions”. Copied web page text with HTML is recognized too.';

  @override
  String get importFormatExample =>
      'Spaghetti Carbonara\nServes: 2\n\nIngredients\n200 g spaghetti\n100 g bacon\n2 eggs\n\nDirections\n1. Cook the spaghetti for 10 minutes.\n2. Fry the bacon.\n3. Toss everything with the eggs.';

  @override
  String get importFormatUseExample => 'Use example';

  @override
  String get importPdfScreenTitle => 'Import PDF';

  @override
  String get importPdfIntro =>
      'Choose a PDF file with a recipe. The text in the PDF is read directly on your device. You review the result before it is saved.';

  @override
  String get importPdfPick => 'Choose PDF file';

  @override
  String get importPdfScanHint =>
      'Scanned PDFs often consist of images only and contain no text. Photo import works better for those.';

  @override
  String get importPdfToPhoto => 'Use photo import instead';

  @override
  String get importWebScreenTitle => 'Import web link';

  @override
  String get importWebIntro =>
      'Enter the address of a recipe page. The page is only loaded from the internet when you ask for it. You review the result before it is saved.';

  @override
  String get importWebFieldLabel => 'Web address';

  @override
  String get importWebFieldHint => 'https://www.example.com/recipe';

  @override
  String get importWebLoad => 'Load recipe';

  @override
  String get importWebOfflineNote =>
      'This way needs internet. Only the request to the web page is sent, there is no server of our own. Without a connection, copy the text of the page and paste it as text.';

  @override
  String get importConsentTitle => 'Load web page from the internet?';

  @override
  String importConsentMessage(String host) {
    return 'The page $host is loaded from the internet. Only the request to the web page is sent. No data from the app is transmitted.';
  }

  @override
  String get importConsentRemember => 'Don\'t ask again';

  @override
  String get importConsentConfirm => 'Load page';

  @override
  String get importPhotoScreenTitle => 'Import photo';

  @override
  String get importPhotoIntro =>
      'Take a photo of a recipe from a cookbook or magazine, or pick an image from the gallery. You review the recognized recipe before it is saved.';

  @override
  String get importPhotoPrivacy =>
      'Text recognition runs entirely on your device. The photo is not sent anywhere and is not saved as the recipe image.';

  @override
  String get importPhotoCamera => 'Take photo';

  @override
  String get importPhotoGallery => 'Choose from gallery';

  @override
  String get importPhotoTipsTitle => 'Tips for a good result';

  @override
  String get importPhotoTip1 => 'Good lighting without shadows or reflections.';

  @override
  String get importPhotoTip2 => 'Hold the page straight and flat.';

  @override
  String get importPhotoTip3 =>
      'Get close enough that the text fills the frame.';

  @override
  String get importPhotoTip4 => 'One recipe per photo.';

  @override
  String get importPhotoErrorTip =>
      'Tip: take a sharper photo in good lighting and keep the page straight.';

  @override
  String get importPhotoUnavailableBody =>
      'This device has no text recognition. You can paste the recipe as text or enter it manually instead.';

  @override
  String get importFileTitle => 'Recipe file';

  @override
  String get importFileSubtitle =>
      'Add recipes or a shared week from a neXart cook file.';

  @override
  String get incomingFailed => 'The file could not be opened.';

  @override
  String get incomingIsBackup =>
      'This is a backup. Restore it under “More” › “Backup and restore”.';

  @override
  String get onlineSearchTitle => 'Search products online';

  @override
  String get onlineSearchLabel => 'Product name';

  @override
  String get onlineSearchHint => 'e.g. La Mia Familia four cheese';

  @override
  String get onlineSearchRun => 'Search';

  @override
  String get onlineSearchPrivacy =>
      'The search uses Open Food Facts, an open database, without any account. Only your search words are sent.';

  @override
  String get onlineSearching => 'Searching for products …';

  @override
  String get onlineSearchNothing =>
      'Nothing found. Try other or fewer words, or read the barcode on the package.';

  @override
  String get onlineSearchAttribution =>
      'Data: Open Food Facts (open database, ODbL). Product photos: CC BY-SA.';

  @override
  String onlinePackCount(int count) {
    return '$count pieces per pack';
  }

  @override
  String get onlineLoadingDetails => 'Loading details …';

  @override
  String get onlineConsentTitle => 'Search online?';

  @override
  String get onlineConsentMessage =>
      'Your search words are sent to Open Food Facts or Wikimedia Commons, both open and without an account. Photos are loaded from there. Nothing else is transmitted.';

  @override
  String get onlineConsentConfirm => 'Search';

  @override
  String get onlineHubTitle => 'Search product online';

  @override
  String get onlineHubSubtitle =>
      'Search by name, with photo and pack contents from an open database.';

  @override
  String get onlineProductCardTitle => 'Search by name';

  @override
  String get onlineProductCardText =>
      'Finds name, photo and pack contents on Open Food Facts, no account needed.';

  @override
  String get onlineProductCardButton => 'Search online';

  @override
  String get onlineProductPhotoLoading => 'Loading product photo …';

  @override
  String get onlineProductPhotoFailed =>
      'The product photo could not be loaded. The recipe is created without a photo.';

  @override
  String get onlinePhotoTitle => 'Search photo online';

  @override
  String get onlinePhotoLabel => 'What are you looking for?';

  @override
  String get onlinePhotoHint => 'e.g. four cheese pizza';

  @override
  String get onlinePhotoPrivacy =>
      'The search uses Open Food Facts (product photos) and Wikimedia Commons (free photos), without any account. Only your search words are sent.';

  @override
  String get onlinePhotoSearching => 'Searching for photos …';

  @override
  String get onlinePhotoSectionProducts => 'Product photos · Open Food Facts';

  @override
  String get onlinePhotoSectionCommons => 'Free photos · Wikimedia Commons';

  @override
  String get onlinePhotoNone => 'No photos found.';

  @override
  String onlinePhotoOpen(String title) {
    return 'View photo: $title';
  }

  @override
  String get onlinePhotoUse => 'Use photo';

  @override
  String get onlinePhotoDownloading => 'Loading photo …';

  @override
  String onlinePhotoCredit(String credit) {
    return 'Photo: $credit';
  }

  @override
  String get onlineEditorPhotoButton => 'Search online';

  @override
  String get onlineAddIngredient => 'Search online';

  @override
  String onlineIngredientAdded(String name) {
    return '$name was added as an ingredient.';
  }

  @override
  String get onlineItemSearch => 'Search product online';

  @override
  String get onlineErrorPhotoOffline =>
      'The photo could not be loaded. Check your network.';

  @override
  String get onlineErrorPhoto => 'The photo could not be loaded.';

  @override
  String get onlineErrorCommonsOffline =>
      'No connection to Wikimedia Commons. Check your network.';

  @override
  String get onlineErrorCommonsTimeout =>
      'Wikimedia Commons did not answer in time. Please try again.';

  @override
  String get onlineErrorCommonsSecure =>
      'The secure connection to Wikimedia Commons failed. Check the date and time of your device and the network.';

  @override
  String get onlineErrorCommonsBusy =>
      'Wikimedia Commons is overloaded right now. Please try again in a minute.';

  @override
  String get onlineErrorCommons =>
      'Wikimedia Commons answered unexpectedly. Please try again later.';

  @override
  String planWeekLabel(int week, String range) {
    return 'Week $week · $range';
  }

  @override
  String planWeekRangeSameMonth(String start, String end) {
    return '$start–$end';
  }

  @override
  String planWeekRangeSameYear(String start, String end) {
    return '$start – $end';
  }

  @override
  String planWeekRangeCrossYear(String start, String end) {
    return '$start – $end';
  }

  @override
  String get planPatternRangeSameMonthStart => 'MMM d';

  @override
  String get planPatternRangeSameMonthEnd => 'd, y';

  @override
  String get planPatternRangeSameYearStart => 'MMM d';

  @override
  String get planPatternRangeSameYearEnd => 'MMM d, y';

  @override
  String get planPatternRangeCrossYearStart => 'MMM d, y';

  @override
  String get planPatternRangeCrossYearEnd => 'MMM d, y';

  @override
  String get planPatternDayLong => 'EEEE, MMMM d';

  @override
  String get planPatternDayShort => 'MMM d';

  @override
  String get planPatternDayChip => 'EEE d';

  @override
  String get planRelativeThisWeek => 'Current week';

  @override
  String get planRelativeNextWeek => 'Next week';

  @override
  String get planRelativePreviousWeek => 'Previous week';

  @override
  String planRelativeInWeeks(int count) {
    return 'In $count weeks';
  }

  @override
  String planRelativeWeeksAgo(int count) {
    return '$count weeks ago';
  }

  @override
  String get planPreviousWeekTooltip => 'Previous week';

  @override
  String get planNextWeekTooltip => 'Next week';

  @override
  String get planPickWeekHint => 'Tap to choose another week';

  @override
  String get planGoToCurrentWeek => 'Go to current week';

  @override
  String planNotCurrentHint(String relative) {
    return 'You are not looking at the current week ($relative).';
  }

  @override
  String planSummary(int planned, int total) {
    return '$planned of $total meals planned';
  }

  @override
  String get planEmptyPlanTitle => 'Your meal plan is still empty';

  @override
  String get planEmptyPlanMessage =>
      'Tap “add” on a day and pick a recipe. You do not have to plan every meal, an incomplete week is perfectly fine.';

  @override
  String get planEmptyWeekTitle => 'Nothing is planned this week yet';

  @override
  String get planEmptyWeekMessage =>
      'Tap “add” on a day. With the menu at the top you can also copy a finished week into the next one.';

  @override
  String get planSlotAdd => 'add';

  @override
  String planSlotEmptySemantics(String day, String slot) {
    return '$day, $slot: nothing planned yet';
  }

  @override
  String get planSlotEmptyHint => 'Tap to add a recipe';

  @override
  String planSlotAddAnotherTooltip(String slot) {
    return 'Add another recipe for $slot';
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
    return 'for $names';
  }

  @override
  String planNamesJoin(String others, String last) {
    return '$others and $last';
  }

  @override
  String get planEntryEditHint => 'Tap to edit the meal';

  @override
  String get planHintFromStock => 'from stock';

  @override
  String get planHintBuy => 'needs buying';

  @override
  String get planHintPartial => 'partly from stock';

  @override
  String get planRecipeMissing => 'Recipe no longer exists';

  @override
  String get planDropHere => 'Drop here';

  @override
  String get planActionMove => 'Move';

  @override
  String get planEntryRemoveTooltip => 'Remove recipe from meal';

  @override
  String planEntryRemovedSnack(String recipe) {
    return '“$recipe” removed.';
  }

  @override
  String planEntryAddedSnack(String recipe, String day, String slot) {
    return '“$recipe” planned: $day, $slot.';
  }

  @override
  String planEntryMovedSnack(String day, String slot) {
    return 'Moved to $day, $slot.';
  }

  @override
  String get planMenuCopyWeek => 'Copy week to next week';

  @override
  String get planCopyNothing =>
      'Nothing is planned this week, so there is nothing to copy.';

  @override
  String get planCopyConfirmTitle => 'Copy week?';

  @override
  String planCopyConfirmMessage(int count, String range, String nextRange) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0 from $range will be copied to the next week ($nextRange). Whatever is already planned there stays; the copied recipes are added.';
  }

  @override
  String planCopiedSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
    );
    return '$_temp0 copied to the next week.';
  }

  @override
  String get planCopiedShow => 'Show';

  @override
  String planEditorTitle(String slot, String day) {
    return '$slot · $day';
  }

  @override
  String get planEditorEmpty => 'Nothing is planned for this meal any more.';

  @override
  String get planEditorAddRecipe => 'Add another recipe';

  @override
  String planEditorPickRecipeTitle(String slot) {
    return 'Choose a recipe for $slot';
  }

  @override
  String get planEditorClear => 'Clear whole meal';

  @override
  String get planClearTitle => 'Clear meal?';

  @override
  String planClearMessage(int count, String slot, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'All $count recipes will be',
      one: 'The recipe will be',
    );
    return '$_temp0 removed from $slot on $day.';
  }

  @override
  String get planClearedSnack => 'Meal cleared.';

  @override
  String get planQuantityLabel => 'Amount';

  @override
  String get planQuantityInvalid => 'Please enter an amount greater than 0.';

  @override
  String get planQuantityDecrease => 'Decrease amount';

  @override
  String get planQuantityIncrease => 'Increase amount';

  @override
  String get planPersonsLabel => 'People';

  @override
  String get planPersonsHelp => 'Who eats this recipe?';

  @override
  String get planPersonsNoneInHousehold =>
      'No people have been added to the household yet. You can add them under “Household”.';

  @override
  String planPersonInactive(String name) {
    return '$name (inactive)';
  }

  @override
  String get planMoveTitle => 'Move to';

  @override
  String get planMoveConfirm => 'Move';

  @override
  String get planDayLabel => 'Day';

  @override
  String get planSlotLabel => 'Meal';

  @override
  String get planOtherDate => 'Other date …';

  @override
  String get planDatePickerHelp => 'Choose a date';

  @override
  String get planAddTitle => 'Add to meal plan';

  @override
  String planAddExisting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count recipes are already planned for this meal. The new one is added to them.',
      one:
          '1 recipe is already planned for this meal. The new one is added to it.',
    );
    return '$_temp0';
  }

  @override
  String get planAddConfirm => 'Add to plan';

  @override
  String get planWeekPickerTitle => 'Choose a week';

  @override
  String get planWeekPickerCalendar => 'Pick a date in the calendar';

  @override
  String planWeekPickerSummary(int planned, int total) {
    return '$planned of $total planned';
  }

  @override
  String get planQuantitySheetTitle => 'How much to plan?';

  @override
  String planQuantityBatch(String quantity) {
    return 'One batch makes $quantity.';
  }

  @override
  String planChoiceHousehold(String quantity) {
    return '$quantity · household';
  }

  @override
  String planChoiceBatch(String quantity) {
    return '$quantity · 1 batch';
  }

  @override
  String planChoiceBatches(String quantity, int count) {
    return '$quantity · $count batches';
  }

  @override
  String get planQuantityConfirm => 'Plan it';

  @override
  String planPickerSuggestion(String quantity) {
    return 'Suggested: $quantity';
  }

  @override
  String get planSuggestButton => 'Suggest week';

  @override
  String get planSuggestTitle => 'Week suggestion';

  @override
  String get planSuggestIntro =>
      'Suggestions for the free meals, matching the people, your pantry and some variety. Nothing is planned until you accept.';

  @override
  String get planSuggestMeals => 'Meals';

  @override
  String get planSuggestPersons => 'Who is eating?';

  @override
  String get planSuggestPastWeek =>
      'This week is over. Switch to a current week in the plan.';

  @override
  String get planSuggestNoFreeSlot =>
      'There is no free slot left this week for the chosen meals.';

  @override
  String get planSuggestNoRecipe =>
      'No matching recipe found. Check meals, people and diets.';

  @override
  String get planSuggestNoSlotChosen => 'Choose at least one meal.';

  @override
  String get planSuggestBreakfastHint =>
      'Breakfast is only suggested from recipes tagged “breakfast”.';

  @override
  String get planSuggestOther => 'Different dish';

  @override
  String get planSuggestRemove => 'Leave out';

  @override
  String get planSuggestShuffle => 'Shuffle';

  @override
  String planSuggestApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Accept $count meals',
      one: 'Accept 1 meal',
      zero: 'Nothing to add',
    );
    return '$_temp0';
  }

  @override
  String get planSuggestNoOther => 'There is no other matching recipe.';

  @override
  String planSuggestDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meals planned.',
      one: '1 meal planned.',
    );
    return '$_temp0';
  }

  @override
  String planSuggestChangeQuantity(String quantity) {
    return 'Change amount: $quantity';
  }

  @override
  String get planReasonPantryFull => 'all in stock';

  @override
  String get planReasonPantryPartial => 'partly in stock';

  @override
  String get planReasonFavorite => 'favourite';

  @override
  String get planReasonQuick => 'quick';

  @override
  String get planReasonLongAgo => 'not for a while';

  @override
  String planReasonLeftovers(String names) {
    return 'uses $names';
  }

  @override
  String planSuggestLeftovers(String names) {
    return 'Expiring soon: $names. Matching dishes get priority.';
  }

  @override
  String get planMenuShareWeek => 'Share week';

  @override
  String get planMenuImportWeek => 'Add a shared week';

  @override
  String get weekShareNothing => 'Nothing is planned this week.';

  @override
  String weekShareSubject(String week) {
    return 'Week plan $week';
  }

  @override
  String get weekImportTitle => 'Shared week';

  @override
  String weekImportFrom(String week) {
    return 'Shared: $week';
  }

  @override
  String get weekImportTarget => 'Into which week?';

  @override
  String get weekImportReplace => 'Replace occupied meals';

  @override
  String get weekImportReplaceHint => 'Otherwise the shared dishes are added.';

  @override
  String get weekImportNew => 'new recipe';

  @override
  String weekImportAlready(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meals are already planned like this.',
      one: '1 meal is already planned like this.',
    );
    return '$_temp0';
  }

  @override
  String weekImportUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meals cannot be read.',
      one: '1 meal cannot be read.',
    );
    return '$_temp0';
  }

  @override
  String get weekImportEmpty => 'There is nothing new to add.';

  @override
  String weekImportApply(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count meals',
      one: 'Add 1 meal',
      zero: 'Nothing to add',
    );
    return '$_temp0';
  }

  @override
  String weekImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meals added.',
      one: '1 meal added.',
    );
    return '$_temp0';
  }

  @override
  String get productHubTitle => 'Product';

  @override
  String get productHubSubtitle =>
      'Photograph the barcode, front and back of a package. This creates a recipe with the preparation from the package.';

  @override
  String get productScreenTitle => 'Import a product';

  @override
  String get productIntro =>
      'Photograph the barcode of a package, plus its front and back. This creates a recipe: the package as an ingredient, plus the ingredients the package says you need, and the preparation with timers. You check everything before it is saved.';

  @override
  String get productSectionBarcode => 'Barcode';

  @override
  String get productSectionPhotos => 'Photos of the package';

  @override
  String get productSectionRecipe => 'Recipe';

  @override
  String get productNumberLabel => 'Number below the barcode';

  @override
  String get productNumberHint => 'e.g. 4006381333931';

  @override
  String get productLookup => 'Look up';

  @override
  String get productLookupPrivacy =>
      'Looking up only sends the number to Open Food Facts, an open food database. If it has a product photo, the app loads it. Your photos and texts stay on your device.';

  @override
  String get productFoundSource =>
      'Source: Open Food Facts (open database, ODbL)';

  @override
  String get productNotFound =>
      'Open Food Facts has no product for this number. Photograph the front and back or enter the name yourself.';

  @override
  String get productPhotoFront => 'Front';

  @override
  String get productPhotoBack => 'Back';

  @override
  String get productPhotoFrontHint => 'for the name of the product';

  @override
  String get productPhotoBackHint => 'for preparation and ingredients';

  @override
  String get productPhotoNone => 'No photo yet';

  @override
  String productPhotoRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return 'Text recognised ($_temp0)';
  }

  @override
  String get productPhotoOnlyCode => 'Only the barcode was recognised';

  @override
  String get productFrontCamera => 'Photograph the front';

  @override
  String get productFrontGallery => 'Choose the front from the gallery';

  @override
  String get productFrontRemove => 'Remove the recognised text of the front';

  @override
  String get productBackCamera => 'Photograph the back';

  @override
  String get productBackGallery => 'Choose the back from the gallery';

  @override
  String get productBackRemove => 'Remove the recognised text of the back';

  @override
  String get productPhotosTip =>
      'Hold the back straight and well lit: that is where the preparation is. Text recognition runs on your device; the photos are not sent anywhere and not saved.';

  @override
  String productBarcodeInPhoto(String code) {
    return 'Barcode recognised in the photo: $code';
  }

  @override
  String get productNameLabel => 'Name of the recipe';

  @override
  String get productNameHint => 'e.g. Maggi Fix for Tomato Bolognese';

  @override
  String productStepsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return 'Preparation: $_temp0 recognised';
  }

  @override
  String get productStepsMissing =>
      'No preparation recognised. Photograph the back or add the steps in the editor.';

  @override
  String productNeedsFound(int count) {
    return 'Ingredients you need as well: $count recognised';
  }

  @override
  String get productNeedsNone =>
      'No additional ingredients recognised. You can add them in the editor.';

  @override
  String get productCreate => 'Create recipe';

  @override
  String get productToPantry => 'Put the package in the pantry';

  @override
  String productPantrySaved(String name) {
    return '$name is now in the pantry.';
  }

  @override
  String get productNothingYet =>
      'Scan a barcode, photograph the package or enter a name.';

  @override
  String get productProgressLookup => 'Looking up the product …';

  @override
  String get productProgressPhoto => 'Reading the photo …';

  @override
  String get productDraftMissingStep =>
      'Preparation as on the package. Add the steps here.';

  @override
  String productDraftServings(int count) {
    return 'According to the package for $count servings.';
  }

  @override
  String productDraftIngredients(String text) {
    return 'Ingredients of the product: $text';
  }

  @override
  String productDraftSourceOff(String code) {
    return 'Open Food Facts, barcode $code';
  }

  @override
  String get productDraftSourcePhoto => 'Product package (photos)';

  @override
  String get productConsentTitle => 'Look the product up at Open Food Facts?';

  @override
  String productConsentMessage(String code) {
    return 'The number $code is sent to Open Food Facts (openfoodfacts.org), an open food database. If it has a product photo, the app loads it. Your photos and texts are not transmitted.';
  }

  @override
  String get productConsentRemember => 'Don\'t ask again';

  @override
  String get productConsentConfirm => 'Look up';

  @override
  String get productErrorInvalidBarcode =>
      'The number is not valid. Check the digits below the barcode (8 or 13 digits).';

  @override
  String get productErrorOffline =>
      'No connection to Open Food Facts. Check your network or photograph the front and back instead.';

  @override
  String get productErrorTimeout =>
      'Open Food Facts did not answer in time. Please try again.';

  @override
  String get productErrorSecure =>
      'The secure connection to Open Food Facts failed. Check your device\'s date and time and the network.';

  @override
  String get productErrorRateLimited =>
      'Open Food Facts is overloaded right now. Please try again in a minute.';

  @override
  String get productErrorServer =>
      'Open Food Facts reports an error. Please try again later.';

  @override
  String get productErrorUnexpected =>
      'Open Food Facts answered unexpectedly. Please try again later.';

  @override
  String get productBarcodeCamera => 'Photograph barcode';

  @override
  String get productBarcodeGallery =>
      'Choose a photo of the barcode from the gallery';

  @override
  String get productBarcodeTip =>
      'Hold the camera about 15 cm in front of the barcode: sharp, well lit and as large as possible in the picture. The camera is operated by your phone\'s camera app, the photo stays on the device. If it does not work, type the number below the barcode.';

  @override
  String get productProgressBarcode => 'Reading the barcode …';

  @override
  String get productErrorNoBarcode =>
      'No barcode was recognised in the photo. Try again from about 15 cm, sharp and well lit, or type the number below the barcode.';

  @override
  String get recipesTitle => 'Recipes';

  @override
  String get recipesSearchHint => 'Search recipes, ingredients or tags';

  @override
  String get recipesSearchClear => 'Clear search';

  @override
  String get recipesFilterButton => 'Filters and sorting';

  @override
  String get recipesFilterTitle => 'Filters and sorting';

  @override
  String get recipesFilterSort => 'Sort by';

  @override
  String get recipesSortName => 'Name (A–Z)';

  @override
  String get recipesSortRecentlyUpdated => 'Recently changed';

  @override
  String get recipesSortRecentlyCooked => 'Recently cooked';

  @override
  String get recipesFilterFavorites => 'Favorites only';

  @override
  String get recipesFilterDuration => 'Maximum time';

  @override
  String get recipesFilterAnyDuration => 'Any';

  @override
  String recipesFilterDurationUpTo(int minutes) {
    return 'up to $minutes min';
  }

  @override
  String get recipesFilterDiets => 'Diet';

  @override
  String get recipesFilterPersons => 'Suitable for';

  @override
  String get recipesFilterPersonsHint =>
      'Shows only recipes that suit all selected people (diets and restrictions).';

  @override
  String get recipesFilterNoPersons =>
      'There are no active people in the household.';

  @override
  String get recipesFilterTags => 'Tags';

  @override
  String get recipesFilterNoTags => 'No tags yet.';

  @override
  String recipesFilterAllTags(int count) {
    return 'Show all $count tags';
  }

  @override
  String get recipesFilterFewerTags => 'Show fewer tags';

  @override
  String recipesFilterShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count recipes',
      one: 'Show 1 recipe',
      zero: 'Show no recipes',
    );
    return '$_temp0';
  }

  @override
  String recipesFilterRemove(String label) {
    return 'Remove filter: $label';
  }

  @override
  String get recipesFilterReset => 'Reset filters';

  @override
  String recipesFilterActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters active',
      one: '1 filter active',
      zero: 'No filters active',
    );
    return '$_temp0';
  }

  @override
  String recipesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipes',
      one: '1 recipe',
    );
    return '$_temp0';
  }

  @override
  String recipesCountFiltered(int shown, int total) {
    return '$shown of $total recipes';
  }

  @override
  String recipesYield(String quantity) {
    return 'Yield: $quantity';
  }

  @override
  String recipesCardDuration(String duration) {
    return 'Time $duration';
  }

  @override
  String get recipesFavoriteAdd => 'Mark as favorite';

  @override
  String get recipesFavoriteRemove => 'Remove favorite';

  @override
  String get recipesFavoriteLabel => 'Favorite';

  @override
  String get recipesConsumptionHint =>
      'Not all ingredients are fully used up in the steps.';

  @override
  String get recipesEmptyTitle => 'No recipes yet';

  @override
  String get recipesEmptyMessage =>
      'Create your first recipe or import one from text, PDF, a web page or a photo.';

  @override
  String get recipesNoResultsTitle => 'No matching recipes';

  @override
  String get recipesNoResultsMessage =>
      'Try a different search or remove some filters.';

  @override
  String get recipesAddTitle => 'Add a recipe';

  @override
  String get recipesNewRecipe => 'New recipe';

  @override
  String get recipesNewRecipeSubtitle => 'Enter it yourself';

  @override
  String get recipesImportRecipe => 'Import a recipe';

  @override
  String get recipesImportRecipeSubtitle =>
      'From text, PDF, web link, photo or product';

  @override
  String get recipesImportFile => 'Import recipe file';

  @override
  String get recipesImportFileSubtitle =>
      'File with exported neXart cook recipes (.json, .gz)';

  @override
  String get recipesSelectMode => 'Select several';

  @override
  String get recipesSelectionCancel => 'Stop selecting';

  @override
  String recipesSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get recipesSelectAll => 'Select all';

  @override
  String get recipesSelectNone => 'Clear selection';

  @override
  String get recipesExportSelected => 'Export selection';

  @override
  String recipesExportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Export $count recipes',
      one: 'Export recipe',
    );
    return '$_temp0';
  }

  @override
  String get recipesExportIntro =>
      'You get a file you can share or import into neXart cook again.';

  @override
  String get recipesExportMinimal => 'Minimal';

  @override
  String get recipesExportMinimalDesc =>
      'Name, ingredients, amounts, steps, tags and time. No images, notes or favorites.';

  @override
  String get recipesExportComplete => 'Complete';

  @override
  String get recipesExportCompleteDesc =>
      'Also images, notes, favorites and timestamps.';

  @override
  String get recipesExportSubject => 'Recipes from neXart cook';

  @override
  String get recipesImportPreviewTitle => 'Import recipe file';

  @override
  String recipesImportSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipes can be imported.',
      one: '1 recipe can be imported.',
      zero: 'No recipe in this file can be imported.',
    );
    return '$_temp0';
  }

  @override
  String get recipesImportNote =>
      'The recipes are added as new recipes. Existing recipes stay unchanged.';

  @override
  String recipesImportSkippedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipes will be skipped',
      one: '1 recipe will be skipped',
    );
    return '$_temp0';
  }

  @override
  String get recipesImportUnreadable => 'The data is incomplete or damaged.';

  @override
  String recipesImportEntryNumber(int number) {
    return 'Entry $number';
  }

  @override
  String get recipesImportConsumptionNote =>
      'Not all ingredients are used in the steps (hint only).';

  @override
  String recipesImportConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count recipes',
      one: 'Import 1 recipe',
    );
    return '$_temp0';
  }

  @override
  String recipesImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recipes imported.',
      one: '1 recipe imported.',
    );
    return '$_temp0';
  }

  @override
  String get recipesImportEmptyFile => 'The file contains no recipes.';

  @override
  String get recipesDetailTitle => 'Recipe';

  @override
  String get recipesNotFound => 'This recipe no longer exists.';

  @override
  String get recipesMoreActions => 'More actions';

  @override
  String get recipesServingsTitle => 'Adjust amount';

  @override
  String get recipesServingsDecrease => 'Decrease amount';

  @override
  String get recipesServingsIncrease => 'Increase amount';

  @override
  String recipesServingsReset(String quantity) {
    return 'Original: $quantity';
  }

  @override
  String recipesServingsScaled(String quantity) {
    return 'Amounts converted to $quantity.';
  }

  @override
  String get recipesScalingBatch => 'Whole batches';

  @override
  String get recipesScalingBatchHelp =>
      'The recipe always makes a fixed amount, e.g. 1 pack for 2 pizzas. Planning uses whole batches and leftovers stay in stock.';

  @override
  String get recipesScalingProportional => 'Proportional';

  @override
  String get recipesScalingProportionalHelp =>
      'Ingredients are calculated proportionally: 3 of 4 portions need 75 % of the ingredients.';

  @override
  String get recipesIngredients => 'Ingredients';

  @override
  String get recipesIngredientsEmpty => 'No ingredients listed.';

  @override
  String get recipesSteps => 'Preparation';

  @override
  String get recipesStepsEmpty => 'No preparation steps listed.';

  @override
  String recipesStepNumber(int number) {
    return 'Step $number';
  }

  @override
  String get recipesStepUses => 'Ingredients:';

  @override
  String recipesStepTimer(String duration) {
    return 'Timer $duration';
  }

  @override
  String get recipesNotes => 'Notes';

  @override
  String get recipesSource => 'Source';

  @override
  String recipesLastCooked(String date) {
    return 'Last cooked: $date';
  }

  @override
  String get recipesConsumptionIncomplete =>
      'Not all ingredients are fully used up in the steps. This can lead to differences in stock and shopping list.';

  @override
  String recipesConsumptionAffected(String names) {
    return 'Affected: $names';
  }

  @override
  String get recipesConsumptionFix => 'Review';

  @override
  String get recipesCook => 'Cook';

  @override
  String get recipesAddToPlan => 'Add to plan';

  @override
  String get recipesDuplicate => 'Duplicate';

  @override
  String recipesDuplicateName(String name) {
    return '$name (copy)';
  }

  @override
  String get recipesDuplicated => 'Recipe duplicated.';

  @override
  String get recipesShare => 'Share and export';

  @override
  String get recipesDeleteTitle => 'Delete recipe?';

  @override
  String recipesDeleteMessage(String name) {
    return '“$name” will be deleted permanently. Planned meals with this recipe will be removed from the week plan.';
  }

  @override
  String get recipesDeleted => 'Recipe deleted.';

  @override
  String get recipesPickerTitle => 'Choose a recipe';

  @override
  String get recipesPickerFitsPersons => 'Suits selected people';

  @override
  String recipesPickerFitsPersonsNames(String names) {
    return 'Suits: $names';
  }

  @override
  String get recipesPickerNoRecipes => 'You do not have any recipes yet.';

  @override
  String get recipesMarkCooked => 'Mark as cooked';

  @override
  String recipesMarkedCooked(String name) {
    return '“$name” marked as cooked.';
  }

  @override
  String get recipesPickerGroupReady => 'Possible with your pantry';

  @override
  String get recipesPickerGroupPartial => 'Partly possible';

  @override
  String get recipesPickerGroupOther => 'More recipes';

  @override
  String get recipesPickerAvailabilityHint =>
      'Sorted by plan and pantry: dishes you can still make from what is left come first.';

  @override
  String get recipesPickerAllAvailable => 'all there';

  @override
  String recipesPickerPartial(int have, int total) {
    return '$have of $total ingredients there';
  }

  @override
  String recipesPickerMissing(String names, int more) {
    String _temp0 = intl.Intl.pluralLogic(
      more,
      locale: localeName,
      other: ' and $more more',
      zero: '',
    );
    return 'Missing: $names$_temp0';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageHint =>
      'The language changes immediately and is saved.';

  @override
  String get settingsSectionTheme => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsSectionCooking => 'Cooking mode';

  @override
  String get settingsVisualAlert => 'Visual timer alert';

  @override
  String get settingsVisualAlertHint =>
      'When a timer finishes, the alert is also shown in coral and teal. Helpful in noisy kitchens or if you have trouble hearing.';

  @override
  String get settingsReduceMotion => 'Reduce motion';

  @override
  String get settingsReduceMotionHint =>
      'The app avoids unnecessary animations. The visual timer alert stays visible but no longer flashes. The system setting “Remove animations” is respected as well.';

  @override
  String get settingsHaptics => 'Haptic feedback';

  @override
  String get settingsHapticsHint =>
      'A short vibration when moving on in cooking mode and when a timer alert goes off, if your device supports it.';

  @override
  String get settingsKeepScreenOn => 'Keep screen on';

  @override
  String get settingsKeepScreenOnHint =>
      'The screen stays on in cooking mode so it does not go dark while you cook.';

  @override
  String get settingsSectionCategories => 'Categories';

  @override
  String get settingsCategoriesHint =>
      'Shopping items are sorted by category. The default categories are fixed; you can add your own and delete them again.';

  @override
  String get settingsCategoriesSystem => 'Default categories';

  @override
  String get settingsCategoriesCustom => 'Your categories';

  @override
  String get settingsCategoriesNoCustom => 'No categories of your own yet.';

  @override
  String get settingsCategoryAdd => 'Add your own category';

  @override
  String get settingsCategoryAddTitle => 'New category';

  @override
  String get settingsCategoryName => 'Category name';

  @override
  String get settingsCategoryErrorEmpty => 'Please enter a name.';

  @override
  String get settingsCategoryErrorDuplicate =>
      'A category with this name already exists.';

  @override
  String settingsCategoryDeleteTitle(String name) {
    return 'Delete category “$name”?';
  }

  @override
  String get settingsCategoryDeleteMessage =>
      'Items you added by hand to this category move to “Other”. Recipes stay unchanged.';

  @override
  String settingsCategoryAdded(String name) {
    return 'Category “$name” added.';
  }

  @override
  String settingsCategoryDeleted(String name) {
    return 'Category “$name” deleted.';
  }

  @override
  String settingsCategoryDeleteTooltip(String name) {
    return 'Delete category “$name”';
  }

  @override
  String settingsCategorySystemSemantics(String name) {
    return '$name, default category';
  }

  @override
  String get settingsSectionData => 'Data';

  @override
  String get settingsBackupTile => 'Backup and restore';

  @override
  String get settingsBackupTileHint =>
      'Save your data as a file, optionally encrypted with a password, or restore it from a file.';

  @override
  String get settingsSectionPrivacy => 'Privacy';

  @override
  String get settingsPrivacyOffline =>
      'All data stays on your device. neXart cook works offline, collects no telemetry and sends nothing to third parties on its own.';

  @override
  String get settingsPrivacyInternet =>
      'The internet is only used when you explicitly trigger it: when importing a recipe from a web page, when looking up a product by its barcode (only the number is sent to Open Food Facts), when searching online for products and photos (only your search words are sent to Open Food Facts or Wikimedia Commons, and photos are loaded from there) and when sending the shopping list to your Bring! account or comparing it with your Bring! list (the app then also loads Bring!\'s public item names). Otherwise you pass backups and shopping lists on yourself through the share menu – you decide where they go. Wi-Fi sync sends data, encrypted, only between your phones on the same network.';

  @override
  String get settingsSectionLimits => 'Known limitations';

  @override
  String get settingsLimitTimer =>
      'There is no notification when a timer finishes while the app is closed or in the background. The remaining time keeps being calculated correctly, but the alert only appears once you reopen the app.';

  @override
  String get settingsLimitOcr =>
      'Text recognition for photos and reading PDFs are heuristic. Always check imported recipes before you save them.';

  @override
  String get settingsLimitBring =>
      'Bring! is reached through its unofficial interface. If Bring! changes it, sending may stop working; the share menu still helps then. Otherwise Bring! only accepts recipe links from other apps.';

  @override
  String get settingsLimitBackup =>
      'There is no automatic backup and no synchronisation between devices. Create a backup regularly.';

  @override
  String get settingsSectionAbout => 'About neXart cook';

  @override
  String get settingsAboutTagline =>
      'Recipes, meal plan and shopping list – offline on your device.';

  @override
  String settingsAboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsLicenses => 'Open-source licenses';

  @override
  String get settingsLicensesHint =>
      'Libraries in use, including Tesseract for text recognition.';

  @override
  String get settingsWebConsent => 'Web link import without asking';

  @override
  String get settingsWebConsentHint =>
      'When on, importing a web link loads the page right away without asking first. Otherwise you confirm every request.';

  @override
  String get settingsPrivacyScanner =>
      'The app reads barcodes and texts on packages from photos you take with your phone\'s camera app, entirely on the device. It needs no camera permission and sends neither photos nor usage data anywhere.';

  @override
  String get settingsProductConsent => 'Product lookup without asking';

  @override
  String get settingsProductConsentHint =>
      'When on, the product import looks the number up at Open Food Facts right away without asking first. Otherwise you confirm every lookup.';

  @override
  String get settingsOnlineConsent => 'Online search without asking';

  @override
  String get settingsOnlineConsentHint =>
      'When on, the search for products and photos sends your search words to Open Food Facts or Wikimedia Commons without asking first.';

  @override
  String get settingsLimitProduct =>
      'Open Food Facts does not know every product, and its entries come from volunteers: names can contain typos, amounts can be missing. The database usually has no preparation. It comes from text recognition of a photo of the back and has to be checked. The app reads barcodes from photos; for blurry shots, typing the number helps.';

  @override
  String get settingsPrivacyVoice =>
      'Voice control in cooking mode uses only on-device speech recognition and listens only while switched on there. No audio leaves the phone.';

  @override
  String get shoppingTitle => 'Shopping';

  @override
  String shoppingWeekLabel(int week) {
    return 'Week $week';
  }

  @override
  String shoppingWeekRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String get shoppingWeekCurrent => 'This week';

  @override
  String get shoppingWeekPrevious => 'Previous week';

  @override
  String get shoppingWeekNext => 'Next week';

  @override
  String get shoppingWeekFollowPlan => 'Like meal plan';

  @override
  String get shoppingWeekInfo =>
      'Leftovers from earlier meals in the current week are taken into account. You only buy what is really missing.';

  @override
  String shoppingProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get shoppingProgressAllDone => 'All done';

  @override
  String get shoppingPantryButton => 'Manage pantry';

  @override
  String get shoppingAddItem => 'Add item';

  @override
  String get shoppingMenuClearChecked => 'Remove checked items';

  @override
  String get shoppingMenuUncheckAll => 'Reset all checkmarks';

  @override
  String get shoppingClearCheckedTitle => 'Remove checked items?';

  @override
  String get shoppingClearCheckedMessage =>
      'Checked items you added by hand are deleted. Checked items from the meal plan are marked as open again because they are calculated from the meal plan.';

  @override
  String get shoppingNothingChecked => 'Nothing is checked.';

  @override
  String get shoppingClearedSnack => 'Checked items removed.';

  @override
  String get shoppingUncheckedSnack => 'All checkmarks reset.';

  @override
  String get shoppingSourceAuto => 'From meal plan';

  @override
  String get shoppingSourceManual => 'Added by hand';

  @override
  String get shoppingStatusOpen => 'open';

  @override
  String get shoppingStatusDone => 'done';

  @override
  String shoppingLineSemantics(String item, String status) {
    return '$item, $status';
  }

  @override
  String shoppingGroupOpen(int count) {
    return '$count open';
  }

  @override
  String get shoppingEmptyTitle => 'Nothing to buy';

  @override
  String get shoppingEmptyMessage =>
      'Plan meals in the meal plan – what you are missing will show up here.';

  @override
  String get shoppingEmptyManualHint =>
      'You can also add your own items by hand, for example toothpaste or drinks.';

  @override
  String shoppingShareHeader(String weekLabel, String range) {
    return 'Shopping list $weekLabel ($range)';
  }

  @override
  String get shoppingShareSubject => 'Shopping list';

  @override
  String get shoppingShareNothing => 'Nothing to share: all items are done.';

  @override
  String get shoppingShareFailed =>
      'The list could not be shared. Please try again.';

  @override
  String get shoppingDialogEditTitle => 'Edit item';

  @override
  String get shoppingFieldName => 'Name';

  @override
  String get shoppingFieldAmount => 'Amount (optional)';

  @override
  String get shoppingFieldAmountRequired => 'Amount';

  @override
  String get shoppingFieldAmountHint => 'e.g. 500 or 1.5';

  @override
  String get shoppingFieldUnit => 'Unit';

  @override
  String get shoppingFieldCategory => 'Category';

  @override
  String get shoppingErrorName => 'Please enter a name.';

  @override
  String get shoppingErrorAmount =>
      'Please enter a number greater than 0, e.g. 1.5 or 1/2.';

  @override
  String get shoppingErrorAmountRequired =>
      'Please enter an amount greater than 0.';

  @override
  String shoppingItemAdded(String name) {
    return '“$name” added.';
  }

  @override
  String shoppingItemDeleted(String name) {
    return '“$name” deleted.';
  }

  @override
  String shoppingItemActions(String name) {
    return 'Actions for $name';
  }

  @override
  String get shoppingPantryTitle => 'Pantry';

  @override
  String get shoppingPantryInfo =>
      'This is what you have at home. Whatever you check off on the shopping list lands here automatically; cooking takes it out again. Ingredients you have reduce what you need to buy when name and unit match the recipe (kg and g yes, pieces and g no). With a best-before date you see what needs using up.';

  @override
  String get shoppingPantryEmptyTitle => 'Your pantry is empty';

  @override
  String get shoppingPantryEmptyMessage =>
      'Whatever you check off on the shopping list lands here. You can also add ingredients by hand, for example 1 kg of flour. You then only buy them when they are really missing.';

  @override
  String get shoppingPantryAdd => 'Add ingredient';

  @override
  String get shoppingPantryEditTitle => 'Edit pantry item';

  @override
  String get shoppingPantryNameHint =>
      'As in the ingredient list, e.g. “flour”';

  @override
  String shoppingPantryRemoved(String name) {
    return '“$name” removed from the pantry.';
  }

  @override
  String get shoppingPantryBought => 'bought';

  @override
  String get shoppingSuggestIngredient => 'ingredient';

  @override
  String get shoppingSuggestEarlier => 'earlier';

  @override
  String get shoppingSuggestRecipe => 'recipe';

  @override
  String get shoppingQuickAddHint => 'Quick add, e.g. 2 l milk';

  @override
  String get shoppingQuickAdd => 'Quick add';

  @override
  String shoppingQuickAddedOne(String name) {
    return '“$name” added.';
  }

  @override
  String shoppingQuickAddedMany(int count) {
    return '$count items added.';
  }

  @override
  String get shoppingStartMode => 'Start shopping';

  @override
  String get shoppingModeTitle => 'Shopping mode';

  @override
  String shoppingModeProgress(int done, int total) {
    return '$done of $total in the cart';
  }

  @override
  String get shoppingModeAllDone => 'Everything is in the cart!';

  @override
  String shoppingModeDone(int count) {
    return 'In the cart ($count)';
  }

  @override
  String get shoppingModeFinish => 'Done';

  @override
  String get shoppingModeEmpty => 'There is nothing on the list for this week.';

  @override
  String get shoppingAisleOrder => 'Aisle order';

  @override
  String get shoppingAisleOrderHint =>
      'Put the departments in the order you walk through your shop. The list and shopping mode follow it.';

  @override
  String shoppingAisleUp(String name) {
    return 'Move $name up';
  }

  @override
  String shoppingAisleDown(String name) {
    return 'Move $name down';
  }

  @override
  String get shoppingAisleReset => 'Default';

  @override
  String get pantryDueTitle => 'Use soon';

  @override
  String get pantryOtherTitle => 'Also in stock';

  @override
  String get pantryExpiredHint =>
      'Expired items no longer count for the shopping list or suggestions. If something is still good, change its date.';

  @override
  String pantryExpired(String date) {
    return 'expired on $date';
  }

  @override
  String get pantryExpiresToday => 'expires today';

  @override
  String get pantryExpiresTomorrow => 'expires tomorrow';

  @override
  String pantryDaysLeft(int count) {
    return '$count days left';
  }

  @override
  String pantryBestBefore(String date) {
    return 'best before $date';
  }

  @override
  String get pantryExpiryLabel => 'Best before (optional)';

  @override
  String get pantryExpiry3Days => '3 days';

  @override
  String get pantryExpiry1Week => '1 week';

  @override
  String get pantryExpiry2Weeks => '2 weeks';

  @override
  String get pantryExpiry1Month => '1 month';

  @override
  String get pantryExpiryPick => 'Date …';

  @override
  String get pantryExpiryNone => 'No date';

  @override
  String get pantryLeftoversTitle => 'Use it up';

  @override
  String pantryLeftoversUses(String names) {
    return 'uses $names';
  }

  @override
  String pantryLeftoversPlan(String name) {
    return 'Plan: $name';
  }

  @override
  String pantryLeftoversNone(String names) {
    return 'No matching recipe yet for $names.';
  }

  @override
  String get pantryLeftoversPlanned =>
      'Everything due soon is already planned.';

  @override
  String get shelfLifeTitle => 'How long will this keep?';

  @override
  String get shelfLifeIntro =>
      'With a date, the app reminds you in time and suggests recipes that use it.';

  @override
  String get shelfLifeAction => 'Add best-before dates';

  @override
  String get shelfLifeSnackAction => 'Dates';

  @override
  String pantryLeftoversInPlan(String names) {
    return 'Already planned: $names';
  }

  @override
  String get syncTitle => 'Wi-Fi sync';

  @override
  String get syncSubtitle => 'With another phone in your household';

  @override
  String get syncIntro =>
      'Syncs recipes, the week plan, shopping, pantry and people with another phone. Both must be on the same Wi-Fi; nothing goes to the internet.';

  @override
  String get syncDeviceName => 'Name of this phone';

  @override
  String get syncWait => 'Wait for the other phone';

  @override
  String get syncWaitHint => 'On one of the two phones.';

  @override
  String get syncJoin => 'Connect to the waiting phone';

  @override
  String get syncJoinHint => 'On the other phone.';

  @override
  String get syncRules =>
      'The first time everything is combined. After that, changes and deletions travel along. If both changed the same thing, the newer recipe wins, otherwise the waiting phone when in doubt. Settings stay on each phone.';

  @override
  String get syncWaiting => 'Waiting for the other phone …';

  @override
  String get syncWaitingHint =>
      'Choose “Connect to the waiting phone” there. If this phone does not appear, type this address there:';

  @override
  String get syncNoAddress => 'No Wi-Fi address found. Is Wi-Fi on?';

  @override
  String get syncSearching => 'Looking for waiting phones …';

  @override
  String get syncUnnamed => 'Phone';

  @override
  String get syncManualLabel => 'Address of the other phone';

  @override
  String get syncAddressError =>
      'Enter the address as shown on the other phone, e.g. 192.168.1.23.';

  @override
  String get syncConnect => 'Connect';

  @override
  String get syncConnecting => 'Connecting …';

  @override
  String get syncCompare => 'Does the other phone show the same number?';

  @override
  String get syncCompareHint =>
      'Only if the numbers match is nobody listening in.';

  @override
  String get syncCompareYes => 'Yes, sync';

  @override
  String get syncCompareNo => 'No, cancel';

  @override
  String get syncWaitingConfirm =>
      'Waiting for confirmation on the other phone …';

  @override
  String get syncRunning => 'Syncing …';

  @override
  String syncDone(String name) {
    return 'Synced with $name.';
  }

  @override
  String get syncNoChanges => 'Nothing changed on this phone.';

  @override
  String get syncChangesHere => 'On this phone:';

  @override
  String syncAdded(int count) {
    return '$count new';
  }

  @override
  String syncChanged(int count) {
    return '$count changed';
  }

  @override
  String syncRemoved(int count) {
    return '$count removed';
  }

  @override
  String get syncKindCategories => 'Categories';

  @override
  String get syncKindPersons => 'People';

  @override
  String get syncKindRecipes => 'Recipes';

  @override
  String get syncKindMeals => 'Meals';

  @override
  String get syncKindShopping => 'Shopping items';

  @override
  String get syncKindChecks => 'Ticked';

  @override
  String get syncKindPantry => 'Pantry';

  @override
  String get syncErrorUnreachable =>
      'The other phone cannot be reached. Are both on the same Wi-Fi, and is it still waiting?';

  @override
  String get syncErrorLost =>
      'The connection was lost. Just start the sync again.';

  @override
  String get syncErrorCancelled => 'The other phone cancelled.';

  @override
  String get syncErrorTimeout => 'The other phone did not answer in time.';

  @override
  String get syncErrorProtocol =>
      'The other side does not understand this sync. Do both phones run the same version of neXart cook?';

  @override
  String get syncErrorData =>
      'The data could not be combined. Nothing was changed on this phone.';

  @override
  String get syncErrorFailed => 'The sync did not work.';
}
