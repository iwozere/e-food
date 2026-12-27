import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Platewise'**
  String get appTitle;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get actionCopy;

  /// No description provided for @actionDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get actionDetails;

  /// No description provided for @actionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get actionRestore;

  /// No description provided for @actionOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get actionOk;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// No description provided for @actionView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get actionView;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String commonError(String error);

  /// No description provided for @mealBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get mealSnack;

  /// No description provided for @sourceBarcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get sourceBarcode;

  /// No description provided for @sourceDish.
  ///
  /// In en, this message translates to:
  /// **'Cooked dish'**
  String get sourceDish;

  /// No description provided for @mealTypeHeader.
  ///
  /// In en, this message translates to:
  /// **'MEAL TYPE'**
  String get mealTypeHeader;

  /// No description provided for @confHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get confHigh;

  /// No description provided for @confMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get confMedium;

  /// No description provided for @confLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get confLow;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @resultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Analysis Results'**
  String get resultsTitle;

  /// No description provided for @resultsAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get resultsAddItem;

  /// No description provided for @resultsUtensilWarning.
  ///
  /// In en, this message translates to:
  /// **'Utensil not clearly visible — estimates may be less accurate.'**
  String get resultsUtensilWarning;

  /// No description provided for @resultsScaleConfidence.
  ///
  /// In en, this message translates to:
  /// **'Scale confidence'**
  String get resultsScaleConfidence;

  /// No description provided for @resultsScaleConfidenceBody.
  ///
  /// In en, this message translates to:
  /// **'High: utensil clearly visible and unobstructed.\nMedium: utensil partially visible or at an angle.\nLow: utensil barely visible — portion sizes may be inaccurate.'**
  String get resultsScaleConfidenceBody;

  /// No description provided for @resultsScaleConfidenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Scale confidence: {level}'**
  String resultsScaleConfidenceLabel(String level);

  /// No description provided for @resultsLowConfidenceNudge.
  ///
  /// In en, this message translates to:
  /// **'Low scale confidence — portion sizes may be off. For a better estimate, retake with the whole utensil flat and fully in frame.'**
  String get resultsLowConfidenceNudge;

  /// No description provided for @resultsRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get resultsRetake;

  /// No description provided for @resultsNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get resultsNotesLabel;

  /// No description provided for @resultsNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. post-run, cheat day'**
  String get resultsNotesHint;

  /// No description provided for @resultsSaveMeal.
  ///
  /// In en, this message translates to:
  /// **'Save meal'**
  String get resultsSaveMeal;

  /// No description provided for @ingredientNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Food item'**
  String get ingredientNameLabel;

  /// No description provided for @ingredientEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get ingredientEdited;

  /// No description provided for @ingredientAiValueTooltip.
  ///
  /// In en, this message translates to:
  /// **'Calorie value from AI (no match in the food databases)'**
  String get ingredientAiValueTooltip;

  /// No description provided for @ingredientRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get ingredientRemove;

  /// No description provided for @ingredientWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight ({unit})'**
  String ingredientWeight(String unit);

  /// No description provided for @ingredientKcalPer100g.
  ///
  /// In en, this message translates to:
  /// **'Energy ({unit})'**
  String ingredientKcalPer100g(String unit);

  /// No description provided for @ingredientMacros.
  ///
  /// In en, this message translates to:
  /// **'Macros (per 100g)'**
  String get ingredientMacros;

  /// No description provided for @ingredientProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein (g)'**
  String get ingredientProtein;

  /// No description provided for @ingredientCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs (g)'**
  String get ingredientCarbs;

  /// No description provided for @ingredientFat.
  ///
  /// In en, this message translates to:
  /// **'Fat (g)'**
  String get ingredientFat;

  /// No description provided for @ingredientIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase weight by 10g'**
  String get ingredientIncrease;

  /// No description provided for @ingredientDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease weight by 10g'**
  String get ingredientDecrease;

  /// No description provided for @captureAnalysing.
  ///
  /// In en, this message translates to:
  /// **'Analysing…'**
  String get captureAnalysing;

  /// No description provided for @captureHint.
  ///
  /// In en, this message translates to:
  /// **'Place utensil beside the plate as scale'**
  String get captureHint;

  /// No description provided for @captureScanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get captureScanBarcode;

  /// No description provided for @captureTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get captureTakePhoto;

  /// No description provided for @capturePickFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Pick from gallery'**
  String get capturePickFromGallery;

  /// No description provided for @captureGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get captureGallery;

  /// No description provided for @capturePlate.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get capturePlate;

  /// No description provided for @captureLoggedToday.
  ///
  /// In en, this message translates to:
  /// **'Logged today'**
  String get captureLoggedToday;

  /// No description provided for @captureMealLogged.
  ///
  /// In en, this message translates to:
  /// **'{name} logged'**
  String captureMealLogged(String name);

  /// No description provided for @captureNoCamera.
  ///
  /// In en, this message translates to:
  /// **'No camera available on this device.'**
  String get captureNoCamera;

  /// No description provided for @captureCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'Camera failed to start: {error}'**
  String captureCameraFailed(String error);

  /// No description provided for @captureTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Request timed out — save photo for later?'**
  String get captureTimedOut;

  /// No description provided for @captureRateLimit.
  ///
  /// In en, this message translates to:
  /// **'Rate limit reached — save photo for later?'**
  String get captureRateLimit;

  /// No description provided for @captureOverloaded.
  ///
  /// In en, this message translates to:
  /// **'Gemini is unavailable right now — save photo for later?'**
  String get captureOverloaded;

  /// No description provided for @captureOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection — save photo for later?'**
  String get captureOffline;

  /// No description provided for @captureNoContent.
  ///
  /// In en, this message translates to:
  /// **'Gemini could not analyse this photo — please try another one.'**
  String get captureNoContent;

  /// No description provided for @captureApiError.
  ///
  /// In en, this message translates to:
  /// **'API error ({code}).'**
  String captureApiError(int code);

  /// No description provided for @captureResponseCutOff.
  ///
  /// In en, this message translates to:
  /// **'Response was cut off — please retake the photo.'**
  String get captureResponseCutOff;

  /// No description provided for @captureCouldNotRead.
  ///
  /// In en, this message translates to:
  /// **'Could not read results — please retake the photo.'**
  String get captureCouldNotRead;

  /// No description provided for @captureUnexpectedError.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get captureUnexpectedError;

  /// No description provided for @captureSaveForLater.
  ///
  /// In en, this message translates to:
  /// **'Save for later'**
  String get captureSaveForLater;

  /// No description provided for @capturePhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Photo saved — analyze it any time from History.'**
  String get capturePhotoSaved;

  /// No description provided for @captureApiKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'Gemini API key missing or invalid.'**
  String get captureApiKeyMissing;

  /// No description provided for @captureErrorDetail.
  ///
  /// In en, this message translates to:
  /// **'Error detail'**
  String get captureErrorDetail;

  /// No description provided for @captureCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get captureCopied;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get settingsSectionCapture;

  /// No description provided for @settingsFork.
  ///
  /// In en, this message translates to:
  /// **'Fork'**
  String get settingsFork;

  /// No description provided for @settingsKnife.
  ///
  /// In en, this message translates to:
  /// **'Knife'**
  String get settingsKnife;

  /// No description provided for @settingsSpoon.
  ///
  /// In en, this message translates to:
  /// **'Spoon'**
  String get settingsSpoon;

  /// No description provided for @settingsDailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily calorie goal'**
  String get settingsDailyGoal;

  /// No description provided for @settingsGoalKcal.
  ///
  /// In en, this message translates to:
  /// **'Goal ({unit})'**
  String settingsGoalKcal(String unit);

  /// No description provided for @settingsAiModel.
  ///
  /// In en, this message translates to:
  /// **'AI Model'**
  String get settingsAiModel;

  /// No description provided for @settingsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get settingsActive;

  /// No description provided for @settingsApiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Gemini API Key'**
  String get settingsApiKeyLabel;

  /// No description provided for @settingsSaveKey.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get settingsSaveKey;

  /// No description provided for @settingsApiKeyHintPrefix.
  ///
  /// In en, this message translates to:
  /// **'Free — no credit card needed. Sign in with a Google account at '**
  String get settingsApiKeyHintPrefix;

  /// No description provided for @settingsGoogleAiStudio.
  ///
  /// In en, this message translates to:
  /// **'Google AI Studio'**
  String get settingsGoogleAiStudio;

  /// No description provided for @settingsApiKeyHintSuffix.
  ///
  /// In en, this message translates to:
  /// **', then tap Get API key → Create API key.'**
  String get settingsApiKeyHintSuffix;

  /// No description provided for @settingsStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// No description provided for @settingsCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating…'**
  String get settingsCalculating;

  /// No description provided for @settingsStorageSummary.
  ///
  /// In en, this message translates to:
  /// **'{db} DB · {photos} photos'**
  String settingsStorageSummary(String db, String photos);

  /// No description provided for @settingsExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export to CSV'**
  String get settingsExportCsv;

  /// No description provided for @settingsCreateBackup.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get settingsCreateBackup;

  /// No description provided for @settingsRestoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get settingsRestoreBackup;

  /// No description provided for @settingsClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear all history'**
  String get settingsClearHistory;

  /// No description provided for @settingsApiKeyRemoved.
  ///
  /// In en, this message translates to:
  /// **'API key removed'**
  String get settingsApiKeyRemoved;

  /// No description provided for @settingsApiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'API key saved and verified ✓'**
  String get settingsApiKeySaved;

  /// No description provided for @settingsApiKeyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid API key — not saved. Check and try again.'**
  String get settingsApiKeyInvalid;

  /// No description provided for @settingsApiKeySavedNoVerify.
  ///
  /// In en, this message translates to:
  /// **'Key saved (could not verify — no internet)'**
  String get settingsApiKeySavedNoVerify;

  /// No description provided for @settingsBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {error}'**
  String settingsBackupFailed(String error);

  /// No description provided for @settingsRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup?'**
  String get settingsRestoreTitle;

  /// No description provided for @settingsRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'This will replace all current data with the backup. The app will reload automatically.'**
  String get settingsRestoreBody;

  /// No description provided for @settingsBackupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get settingsBackupRestored;

  /// No description provided for @settingsRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed: {error}'**
  String settingsRestoreFailed(String error);

  /// No description provided for @settingsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String settingsExportFailed(String error);

  /// No description provided for @settingsClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all history?'**
  String get settingsClearTitle;

  /// No description provided for @settingsClearBody.
  ///
  /// In en, this message translates to:
  /// **'All meals and photos will be permanently deleted.'**
  String get settingsClearBody;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get settingsDeleteAll;

  /// No description provided for @settingsHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared.'**
  String get settingsHistoryCleared;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal History'**
  String get historyTitle;

  /// No description provided for @historyStarred.
  ///
  /// In en, this message translates to:
  /// **'Starred'**
  String get historyStarred;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search meals…'**
  String get historySearchHint;

  /// No description provided for @historyGoalLine.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get historyGoalLine;

  /// No description provided for @historyToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// No description provided for @historyDayTotal.
  ///
  /// In en, this message translates to:
  /// **'{total} / {goal}'**
  String historyDayTotal(String total, String goal);

  /// No description provided for @historyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete meal?'**
  String get historyDeleteTitle;

  /// No description provided for @historyDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete the meal and its photo.'**
  String get historyDeleteBody;

  /// No description provided for @historyMealDeleted.
  ///
  /// In en, this message translates to:
  /// **'Meal deleted'**
  String get historyMealDeleted;

  /// No description provided for @historyPending.
  ///
  /// In en, this message translates to:
  /// **'Pending — not yet analyzed'**
  String get historyPending;

  /// No description provided for @historyStar.
  ///
  /// In en, this message translates to:
  /// **'Star meal'**
  String get historyStar;

  /// No description provided for @historyUnstar.
  ///
  /// In en, this message translates to:
  /// **'Unstar meal'**
  String get historyUnstar;

  /// No description provided for @historyCopyToToday.
  ///
  /// In en, this message translates to:
  /// **'Copy to today'**
  String get historyCopyToToday;

  /// No description provided for @historyCopiedToToday.
  ///
  /// In en, this message translates to:
  /// **'Copied {name} to today'**
  String historyCopiedToToday(String name);

  /// No description provided for @historyMealFallback.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get historyMealFallback;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No meals yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Take a photo to log your first meal'**
  String get historyEmptySubtitle;

  /// No description provided for @utensilFork.
  ///
  /// In en, this message translates to:
  /// **'Fork'**
  String get utensilFork;

  /// No description provided for @utensilKnife.
  ///
  /// In en, this message translates to:
  /// **'Knife'**
  String get utensilKnife;

  /// No description provided for @utensilSpoon.
  ///
  /// In en, this message translates to:
  /// **'Spoon'**
  String get utensilSpoon;

  /// No description provided for @macros.
  ///
  /// In en, this message translates to:
  /// **'Macros'**
  String get macros;

  /// No description provided for @macroProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get macroProtein;

  /// No description provided for @macroCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get macroCarbs;

  /// No description provided for @macroFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get macroFat;

  /// No description provided for @macroAbbrevProtein.
  ///
  /// In en, this message translates to:
  /// **'P'**
  String get macroAbbrevProtein;

  /// No description provided for @macroAbbrevCarbs.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get macroAbbrevCarbs;

  /// No description provided for @macroAbbrevFat.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get macroAbbrevFat;

  /// No description provided for @mealDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal Detail'**
  String get mealDetailTitle;

  /// No description provided for @mealDetailPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending Meal'**
  String get mealDetailPendingTitle;

  /// No description provided for @mealDetailEditMeal.
  ///
  /// In en, this message translates to:
  /// **'Edit meal'**
  String get mealDetailEditMeal;

  /// No description provided for @mealDetailNotFound.
  ///
  /// In en, this message translates to:
  /// **'Meal not found'**
  String get mealDetailNotFound;

  /// No description provided for @mealDetailApiKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'Gemini API key missing.'**
  String get mealDetailApiKeyMissing;

  /// No description provided for @mealDetailRateLimit.
  ///
  /// In en, this message translates to:
  /// **'Rate limit reached — try again in a minute.'**
  String get mealDetailRateLimit;

  /// No description provided for @mealDetailOverloaded.
  ///
  /// In en, this message translates to:
  /// **'Gemini is overloaded — try again in a moment.'**
  String get mealDetailOverloaded;

  /// No description provided for @mealDetailKeyInvalid.
  ///
  /// In en, this message translates to:
  /// **'API key invalid — check Settings.'**
  String get mealDetailKeyInvalid;

  /// No description provided for @mealDetailAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'Analysis failed: {error}'**
  String mealDetailAnalysisFailed(String error);

  /// No description provided for @mealDetailPendingBody.
  ///
  /// In en, this message translates to:
  /// **'This photo was saved but not yet analyzed.'**
  String get mealDetailPendingBody;

  /// No description provided for @mealDetailAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Analyzing…'**
  String get mealDetailAnalyzing;

  /// No description provided for @mealDetailAnalyzeNow.
  ///
  /// In en, this message translates to:
  /// **'Analyze now'**
  String get mealDetailAnalyzeNow;

  /// No description provided for @mealDetailConf.
  ///
  /// In en, this message translates to:
  /// **'Conf: {level}'**
  String mealDetailConf(String level);

  /// No description provided for @mealDetailIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get mealDetailIngredients;

  /// No description provided for @mealDetailIngredientsFromDish.
  ///
  /// In en, this message translates to:
  /// **'Ingredients (from cooked dish)'**
  String get mealDetailIngredientsFromDish;

  /// No description provided for @mealDetailItemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{weight} · {density}'**
  String mealDetailItemSubtitle(String weight, String density);

  /// No description provided for @mealDetailDishMeal.
  ///
  /// In en, this message translates to:
  /// **'Cooked dish portion'**
  String get mealDetailDishMeal;

  /// No description provided for @mealDetailPortion.
  ///
  /// In en, this message translates to:
  /// **'{weight} portion'**
  String mealDetailPortion(String weight);

  /// No description provided for @mealDetailGoToDish.
  ///
  /// In en, this message translates to:
  /// **'Go to dish'**
  String get mealDetailGoToDish;

  /// No description provided for @mealDetailEditDish.
  ///
  /// In en, this message translates to:
  /// **'Edit dish'**
  String get mealDetailEditDish;

  /// No description provided for @mealEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit meal'**
  String get mealEditTitle;

  /// No description provided for @mealEditNewItem.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get mealEditNewItem;

  /// No description provided for @mealEditSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get mealEditSaveChanges;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// No description provided for @insightsCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get insightsCurrentStreak;

  /// No description provided for @insightsNoStreak.
  ///
  /// In en, this message translates to:
  /// **'No streak yet'**
  String get insightsNoStreak;

  /// No description provided for @insightsStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String insightsStreakDays(int count);

  /// No description provided for @insightsAvgIntake.
  ///
  /// In en, this message translates to:
  /// **'AVERAGE DAILY INTAKE'**
  String get insightsAvgIntake;

  /// No description provided for @insightsLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get insightsLast7;

  /// No description provided for @insightsLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get insightsLast30;

  /// No description provided for @insightsAvgMacros.
  ///
  /// In en, this message translates to:
  /// **'AVERAGE DAILY MACROS'**
  String get insightsAvgMacros;

  /// No description provided for @insightsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'THIS WEEK'**
  String get insightsThisWeek;

  /// No description provided for @insightsDaysLogged.
  ///
  /// In en, this message translates to:
  /// **'Days logged'**
  String get insightsDaysLogged;

  /// No description provided for @insightsOverGoal.
  ///
  /// In en, this message translates to:
  /// **'Over goal'**
  String get insightsOverGoal;

  /// No description provided for @insightsOutOf7.
  ///
  /// In en, this message translates to:
  /// **'{n} / 7'**
  String insightsOutOf7(int n);

  /// No description provided for @insightsTopMeals.
  ///
  /// In en, this message translates to:
  /// **'MOST LOGGED MEALS'**
  String get insightsTopMeals;

  /// No description provided for @insightsCount.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String insightsCount(int count);

  /// No description provided for @insightsApproxKcal.
  ///
  /// In en, this message translates to:
  /// **'~{energy}'**
  String insightsApproxKcal(String energy);

  /// No description provided for @dishesTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooked dishes'**
  String get dishesTitle;

  /// No description provided for @dishesCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{density} · {weight}'**
  String dishesCardSubtitle(String density, String weight);

  /// No description provided for @dishesDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get dishesDuplicate;

  /// No description provided for @dishesCopySuffix.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String dishesCopySuffix(String name);

  /// No description provided for @dishesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete cooked dish?'**
  String get dishesDeleteTitle;

  /// No description provided for @dishesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String dishesDeleteBody(String name);

  /// No description provided for @dishesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No cooked dishes yet'**
  String get dishesEmptyTitle;

  /// No description provided for @dishesEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap + to add a dish you cooked'**
  String get dishesEmptySubtitle;

  /// No description provided for @dishesNew.
  ///
  /// In en, this message translates to:
  /// **'New cooked dish'**
  String get dishesNew;

  /// No description provided for @dishDetailFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooked dish'**
  String get dishDetailFallbackTitle;

  /// No description provided for @dishDetailNotFound.
  ///
  /// In en, this message translates to:
  /// **'Cooked dish not found'**
  String get dishDetailNotFound;

  /// No description provided for @dishYield.
  ///
  /// In en, this message translates to:
  /// **'Yield: {weight}'**
  String dishYield(String weight);

  /// No description provided for @dishLogPortion.
  ///
  /// In en, this message translates to:
  /// **'Log a portion'**
  String get dishLogPortion;

  /// No description provided for @logPortionQuestion.
  ///
  /// In en, this message translates to:
  /// **'How much did you eat?'**
  String get logPortionQuestion;

  /// No description provided for @logPortionLogMeal.
  ///
  /// In en, this message translates to:
  /// **'Log meal'**
  String get logPortionLogMeal;

  /// No description provided for @barcodeScanError.
  ///
  /// In en, this message translates to:
  /// **'Could not read barcode — try again'**
  String get barcodeScanError;

  /// No description provided for @barcodeScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point at the barcode on the package'**
  String get barcodeScanHint;

  /// No description provided for @barcodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode: {code}'**
  String barcodeTitle(String code);

  /// No description provided for @barcodeProductFallback.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get barcodeProductFallback;

  /// No description provided for @barcodeProductName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get barcodeProductName;

  /// No description provided for @barcodePack.
  ///
  /// In en, this message translates to:
  /// **'Pack: {value}'**
  String barcodePack(String value);

  /// No description provided for @barcodeHowMuch.
  ///
  /// In en, this message translates to:
  /// **'How much did you have?'**
  String get barcodeHowMuch;

  /// No description provided for @barcodeTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {energy}'**
  String barcodeTotal(String energy);

  /// No description provided for @barcodeLogMeal.
  ///
  /// In en, this message translates to:
  /// **'Log this meal'**
  String get barcodeLogMeal;

  /// No description provided for @barcodeAddToDish.
  ///
  /// In en, this message translates to:
  /// **'Add to cooked dish'**
  String get barcodeAddToDish;

  /// No description provided for @barcodeAddMoreItems.
  ///
  /// In en, this message translates to:
  /// **'Add more items'**
  String get barcodeAddMoreItems;

  /// No description provided for @barcodeLoggedSnack.
  ///
  /// In en, this message translates to:
  /// **'{name} logged ({energy})'**
  String barcodeLoggedSnack(String name, String energy);

  /// No description provided for @barcodeNutritionHeader.
  ///
  /// In en, this message translates to:
  /// **'Nutrition per 100 g / 100 ml'**
  String get barcodeNutritionHeader;

  /// No description provided for @barcodeEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy ({unit})'**
  String barcodeEnergy(String unit);

  /// No description provided for @barcodeEnterManually.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get barcodeEnterManually;

  /// No description provided for @barcodeNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Product not found'**
  String get barcodeNotFoundTitle;

  /// No description provided for @barcodeDbUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach product database.'**
  String get barcodeDbUnreachable;

  /// No description provided for @barcodeNoProduct.
  ///
  /// In en, this message translates to:
  /// **'No product found for barcode {code}.'**
  String barcodeNoProduct(String code);

  /// No description provided for @barcodeContribute.
  ///
  /// In en, this message translates to:
  /// **'Contribute to Open Food Facts'**
  String get barcodeContribute;

  /// No description provided for @barcodeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Product name is required'**
  String get barcodeNameRequired;

  /// No description provided for @barcodeProductNameStar.
  ///
  /// In en, this message translates to:
  /// **'Product name *'**
  String get barcodeProductNameStar;

  /// No description provided for @barcodeKcalPer100.
  ///
  /// In en, this message translates to:
  /// **'{unit} per 100 g'**
  String barcodeKcalPer100(String unit);

  /// No description provided for @barcodeZeroKcalWarning.
  ///
  /// In en, this message translates to:
  /// **'Logged with 0 {unit} — you can edit it later.'**
  String barcodeZeroKcalWarning(String unit);

  /// No description provided for @builderTitle.
  ///
  /// In en, this message translates to:
  /// **'Build meal'**
  String get builderTitle;

  /// No description provided for @builderAddItemFirst.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item first'**
  String get builderAddItemFirst;

  /// No description provided for @builderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items yet — scan a barcode or add manually'**
  String get builderEmpty;

  /// No description provided for @builderAddManually.
  ///
  /// In en, this message translates to:
  /// **'Add manually'**
  String get builderAddManually;

  /// No description provided for @builderItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String builderItemCount(int count);

  /// No description provided for @builderTotalKcal.
  ///
  /// In en, this message translates to:
  /// **'{energy} total'**
  String builderTotalKcal(String energy);

  /// No description provided for @editorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Dish name is required'**
  String get editorNameRequired;

  /// No description provided for @editorYieldError.
  ///
  /// In en, this message translates to:
  /// **'Yield must be greater than 0'**
  String get editorYieldError;

  /// No description provided for @editorDishName.
  ///
  /// In en, this message translates to:
  /// **'Dish name *'**
  String get editorDishName;

  /// No description provided for @editorYieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Yield ({unit}) *'**
  String editorYieldLabel(String unit);

  /// No description provided for @editorYieldHint.
  ///
  /// In en, this message translates to:
  /// **'Weigh the finished dish'**
  String get editorYieldHint;

  /// No description provided for @editorScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get editorScale;

  /// No description provided for @editorNoIngredients.
  ///
  /// In en, this message translates to:
  /// **'No ingredients yet'**
  String get editorNoIngredients;

  /// No description provided for @editorIngredientLabel.
  ///
  /// In en, this message translates to:
  /// **'Ingredient'**
  String get editorIngredientLabel;

  /// No description provided for @editorChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get editorChooseGallery;

  /// No description provided for @editorAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo (optional)'**
  String get editorAddPhoto;

  /// No description provided for @editorTotalKcal.
  ///
  /// In en, this message translates to:
  /// **'Total: {energy}'**
  String editorTotalKcal(String energy);

  /// No description provided for @editorPer100.
  ///
  /// In en, this message translates to:
  /// **'Per {basis}: {energy}'**
  String editorPer100(String basis, String energy);

  /// No description provided for @editorPer100Unknown.
  ///
  /// In en, this message translates to:
  /// **'Per {basis}: — {unit}'**
  String editorPer100Unknown(String basis, String unit);

  /// No description provided for @editorSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search food database…'**
  String get editorSearchHint;

  /// No description provided for @editorNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get editorNoResults;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get privacyTitle;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'Platewise sends each photo you analyse to Google\'s Gemini API to estimate calories. Photos and meal data are otherwise stored only on this device. You can review this any time in Settings.'**
  String get privacyBody;

  /// No description provided for @privacyAccept.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get privacyAccept;

  /// No description provided for @navLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get navLog;

  /// No description provided for @navKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get navKitchen;

  /// No description provided for @navInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get navInsights;

  /// No description provided for @kitchenTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get kitchenTitle;

  /// No description provided for @kitchenSegmentRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get kitchenSegmentRecipes;

  /// No description provided for @ingredientEstimatedBadge.
  ///
  /// In en, this message translates to:
  /// **'estimate'**
  String get ingredientEstimatedBadge;

  /// No description provided for @cookThisButton.
  ///
  /// In en, this message translates to:
  /// **'Cook this'**
  String get cookThisButton;

  /// No description provided for @cookThisTitle.
  ///
  /// In en, this message translates to:
  /// **'Cook this'**
  String get cookThisTitle;

  /// No description provided for @cookThisHint.
  ///
  /// In en, this message translates to:
  /// **'Adjust the amounts to what you actually used, then weigh the finished dish.'**
  String get cookThisHint;

  /// No description provided for @cookThisExpectedYield.
  ///
  /// In en, this message translates to:
  /// **'Last time ≈ {weight}. Please weigh it.'**
  String cookThisExpectedYield(String weight);

  /// No description provided for @dishCookedFromRecipe.
  ///
  /// In en, this message translates to:
  /// **'Cooked {date} from the recipe'**
  String dishCookedFromRecipe(String date);

  /// No description provided for @barcodeAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to…'**
  String get barcodeAddTo;

  /// No description provided for @addToExistingRecipe.
  ///
  /// In en, this message translates to:
  /// **'Existing recipe'**
  String get addToExistingRecipe;

  /// No description provided for @cookbookNew.
  ///
  /// In en, this message translates to:
  /// **'New recipe'**
  String get cookbookNew;

  /// No description provided for @cookbookEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit recipe'**
  String get cookbookEdit;

  /// No description provided for @cookbookReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check imported recipe'**
  String get cookbookReviewTitle;

  /// No description provided for @cookbookImportLink.
  ///
  /// In en, this message translates to:
  /// **'Import from link'**
  String get cookbookImportLink;

  /// No description provided for @cookbookImportPhoto.
  ///
  /// In en, this message translates to:
  /// **'Import from photo'**
  String get cookbookImportPhoto;

  /// No description provided for @cookbookImportText.
  ///
  /// In en, this message translates to:
  /// **'Paste recipe text'**
  String get cookbookImportText;

  /// No description provided for @cookbookSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search recipes or ingredients'**
  String get cookbookSearchHint;

  /// No description provided for @cookbookSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get cookbookSort;

  /// No description provided for @cookbookSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently changed'**
  String get cookbookSortRecent;

  /// No description provided for @cookbookSortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get cookbookSortName;

  /// No description provided for @cookbookSortKcal.
  ///
  /// In en, this message translates to:
  /// **'Calories per serving'**
  String get cookbookSortKcal;

  /// No description provided for @cookbookKcalPerServing.
  ///
  /// In en, this message translates to:
  /// **'{energy} / serving'**
  String cookbookKcalPerServing(String energy);

  /// No description provided for @cookbookServings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 serving} other{{count} servings}}'**
  String cookbookServings(int count);

  /// No description provided for @cookbookMinutes.
  ///
  /// In en, this message translates to:
  /// **'{min} min'**
  String cookbookMinutes(int min);

  /// No description provided for @cookbookDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete recipe?'**
  String get cookbookDeleteTitle;

  /// No description provided for @cookbookEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recipes yet'**
  String get cookbookEmptyTitle;

  /// No description provided for @cookbookEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your own, or import one from a link, a cookbook photo or copied text.'**
  String get cookbookEmptySubtitle;

  /// No description provided for @cookbookAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add a recipe'**
  String get cookbookAddFirst;

  /// No description provided for @cookbookFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get cookbookFavorite;

  /// No description provided for @cookbookNotFound.
  ///
  /// In en, this message translates to:
  /// **'Recipe not found'**
  String get cookbookNotFound;

  /// No description provided for @cookbookEstimatedNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ingredient has estimated calories. Check it in Edit.} other{{count} ingredients have estimated calories. Check them in Edit.}}'**
  String cookbookEstimatedNote(int count);

  /// No description provided for @cookbookReviewEstimated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 ingredient has AI-estimated calories (highlighted). Check it or search the database instead.} other{{count} ingredients have AI-estimated calories (highlighted). Check them or search the database instead.}}'**
  String cookbookReviewEstimated(int count);

  /// No description provided for @cookbookSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get cookbookSteps;

  /// No description provided for @cookbookServingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get cookbookServingsLabel;

  /// No description provided for @cookbookServingsHint.
  ///
  /// In en, this message translates to:
  /// **'How many servings the amounts below make.'**
  String get cookbookServingsHint;

  /// No description provided for @cookbookPerServing.
  ///
  /// In en, this message translates to:
  /// **'Per serving: {macros}'**
  String cookbookPerServing(String macros);

  /// No description provided for @cookbookTotal.
  ///
  /// In en, this message translates to:
  /// **'Whole recipe: {energy} · {weight} raw'**
  String cookbookTotal(String energy, String weight);

  /// No description provided for @cookbookOptional.
  ///
  /// In en, this message translates to:
  /// **'optional'**
  String get cookbookOptional;

  /// No description provided for @cookbookNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Recipe name is required'**
  String get cookbookNameRequired;

  /// No description provided for @cookbookIngredientsRequired.
  ///
  /// In en, this message translates to:
  /// **'Add at least one ingredient'**
  String get cookbookIngredientsRequired;

  /// No description provided for @cookbookNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Recipe name *'**
  String get cookbookNameLabel;

  /// No description provided for @cookbookPrepMinutes.
  ///
  /// In en, this message translates to:
  /// **'Prep time'**
  String get cookbookPrepMinutes;

  /// No description provided for @cookbookCookMinutes.
  ///
  /// In en, this message translates to:
  /// **'Cook time'**
  String get cookbookCookMinutes;

  /// No description provided for @cookbookTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get cookbookTagsLabel;

  /// No description provided for @cookbookTagsHint.
  ///
  /// In en, this message translates to:
  /// **'dinner, vegetarian, quick'**
  String get cookbookTagsHint;

  /// No description provided for @cookbookDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get cookbookDescriptionLabel;

  /// No description provided for @cookbookSearchInstead.
  ///
  /// In en, this message translates to:
  /// **'Search the database instead'**
  String get cookbookSearchInstead;

  /// No description provided for @cookbookStepHint.
  ///
  /// In en, this message translates to:
  /// **'Describe this step'**
  String get cookbookStepHint;

  /// No description provided for @importLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the link of a recipe page. Most recipe sites work without AI; others are read with Gemini.'**
  String get importLinkHint;

  /// No description provided for @importLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Recipe link'**
  String get importLinkLabel;

  /// No description provided for @importPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Take or choose up to {count} photos of a recipe: cookbook pages, cards or screenshots.'**
  String importPhotoHint(int count);

  /// No description provided for @importTextHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a recipe from a message, a note or a website.'**
  String get importTextHint;

  /// No description provided for @importTextPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Ingredients and steps…'**
  String get importTextPlaceholder;

  /// No description provided for @importButton.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importButton;

  /// No description provided for @importReading.
  ///
  /// In en, this message translates to:
  /// **'Reading recipe…'**
  String get importReading;

  /// No description provided for @importReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Converting ingredients to grams and looking up calories. This can take up to a minute.'**
  String get importReadingHint;

  /// No description provided for @importDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Already imported'**
  String get importDuplicateTitle;

  /// No description provided for @importDuplicateBody.
  ///
  /// In en, this message translates to:
  /// **'A recipe from this link is already in your cookbook.'**
  String get importDuplicateBody;

  /// No description provided for @importOpenExisting.
  ///
  /// In en, this message translates to:
  /// **'Open it'**
  String get importOpenExisting;

  /// No description provided for @importAgain.
  ///
  /// In en, this message translates to:
  /// **'Import again'**
  String get importAgain;

  /// No description provided for @importPasteInstead.
  ///
  /// In en, this message translates to:
  /// **'Paste the text instead'**
  String get importPasteInstead;

  /// No description provided for @importErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this page. Check the link and your connection.'**
  String get importErrorNetwork;

  /// No description provided for @importErrorNoRecipe.
  ///
  /// In en, this message translates to:
  /// **'No recipe found here.'**
  String get importErrorNoRecipe;

  /// No description provided for @importErrorNoRecipePhoto.
  ///
  /// In en, this message translates to:
  /// **'No recipe text found. To log a meal, use the camera on the Log tab.'**
  String get importErrorNoRecipePhoto;

  /// No description provided for @importErrorNoKey.
  ///
  /// In en, this message translates to:
  /// **'This needs a Gemini API key. Add one in Settings.'**
  String get importErrorNoKey;

  /// No description provided for @importErrorAi.
  ///
  /// In en, this message translates to:
  /// **'Gemini couldn\'t read the recipe. Please try again.'**
  String get importErrorAi;

  /// No description provided for @sourceRecipe.
  ///
  /// In en, this message translates to:
  /// **'Recipe'**
  String get sourceRecipe;

  /// No description provided for @logServingButton.
  ///
  /// In en, this message translates to:
  /// **'Log a serving'**
  String get logServingButton;

  /// No description provided for @logServingQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many servings did you eat?'**
  String get logServingQuestion;

  /// No description provided for @mealDetailServings.
  ///
  /// In en, this message translates to:
  /// **'{count} × serving'**
  String mealDetailServings(String count);

  /// No description provided for @mealDetailIngredientsAsLogged.
  ///
  /// In en, this message translates to:
  /// **'Ingredients (as logged)'**
  String get mealDetailIngredientsAsLogged;

  /// No description provided for @mealDetailGoToRecipe.
  ///
  /// In en, this message translates to:
  /// **'Go to recipe'**
  String get mealDetailGoToRecipe;

  /// No description provided for @mealDetailRecipeDeleted.
  ///
  /// In en, this message translates to:
  /// **'The recipe has been deleted.'**
  String get mealDetailRecipeDeleted;

  /// No description provided for @mealDetailCookedFromRecipe.
  ///
  /// In en, this message translates to:
  /// **'Cooked {date} from {recipe}'**
  String mealDetailCookedFromRecipe(String date, String recipe);

  /// No description provided for @dishSaveAsRecipe.
  ///
  /// In en, this message translates to:
  /// **'Save as recipe'**
  String get dishSaveAsRecipe;

  /// No description provided for @dishSaveAsRecipeQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many servings did this batch make?'**
  String get dishSaveAsRecipeQuestion;

  /// No description provided for @dishSavedAsRecipe.
  ///
  /// In en, this message translates to:
  /// **'Saved as recipe'**
  String get dishSavedAsRecipe;

  /// No description provided for @cookStart.
  ///
  /// In en, this message translates to:
  /// **'Start cooking'**
  String get cookStart;

  /// No description provided for @cookModeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cook mode'**
  String get cookModeTooltip;

  /// No description provided for @cookStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {total}'**
  String cookStepOf(int n, int total);

  /// No description provided for @cookStartTimer.
  ///
  /// In en, this message translates to:
  /// **'Start timer · {time}'**
  String cookStartTimer(String time);

  /// No description provided for @cookTimerLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {n} · {time}'**
  String cookTimerLabel(int n, String time);

  /// No description provided for @cookTimerDone.
  ///
  /// In en, this message translates to:
  /// **'Step {n} · done!'**
  String cookTimerDone(int n);

  /// No description provided for @cookTimerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop timer'**
  String get cookTimerStop;

  /// No description provided for @cookTimerNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'{recipe}: timer done'**
  String cookTimerNotificationTitle(String recipe);

  /// No description provided for @cookTimerNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Step {n} is ready.'**
  String cookTimerNotificationBody(int n);

  /// No description provided for @cookTimerChannel.
  ///
  /// In en, this message translates to:
  /// **'Cooking timers'**
  String get cookTimerChannel;

  /// No description provided for @cookBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get cookBack;

  /// No description provided for @cookNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get cookNext;

  /// No description provided for @cookDoneWeigh.
  ///
  /// In en, this message translates to:
  /// **'Done — weigh the dish'**
  String get cookDoneWeigh;

  /// No description provided for @cookNoSteps.
  ///
  /// In en, this message translates to:
  /// **'This recipe has no steps. Check the ingredients, then weigh the dish when it is ready.'**
  String get cookNoSteps;

  /// No description provided for @cookLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave cook mode?'**
  String get cookLeaveTitle;

  /// No description provided for @cookLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Running timers will be stopped.'**
  String get cookLeaveBody;

  /// No description provided for @cookLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get cookLeave;

  /// No description provided for @kitchenSegmentFridge.
  ///
  /// In en, this message translates to:
  /// **'Fridge'**
  String get kitchenSegmentFridge;

  /// No description provided for @fridgeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your fridge is empty'**
  String get fridgeEmptyTitle;

  /// No description provided for @fridgeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add products by scanning a photo of your fridge, scanning barcodes or typing a list. Then see what you can cook.'**
  String get fridgeEmptyBody;

  /// No description provided for @fridgeLocationFridge.
  ///
  /// In en, this message translates to:
  /// **'Fridge'**
  String get fridgeLocationFridge;

  /// No description provided for @fridgeLocationFreezer.
  ///
  /// In en, this message translates to:
  /// **'Freezer'**
  String get fridgeLocationFreezer;

  /// No description provided for @fridgeLocationPantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get fridgeLocationPantry;

  /// No description provided for @fridgeSome.
  ///
  /// In en, this message translates to:
  /// **'some'**
  String get fridgeSome;

  /// No description provided for @fridgeExpired.
  ///
  /// In en, this message translates to:
  /// **'expired'**
  String get fridgeExpired;

  /// No description provided for @fridgeExpiresToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get fridgeExpiresToday;

  /// No description provided for @fridgeExpiresInDays.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day} other{{n} days}}'**
  String fridgeExpiresInDays(int n);

  /// No description provided for @fridgeWhatCanICook.
  ///
  /// In en, this message translates to:
  /// **'What can I cook?'**
  String get fridgeWhatCanICook;

  /// No description provided for @fridgeScanPhoto.
  ///
  /// In en, this message translates to:
  /// **'Scan photo'**
  String get fridgeScanPhoto;

  /// No description provided for @fridgeScanBarcodes.
  ///
  /// In en, this message translates to:
  /// **'Scan barcodes'**
  String get fridgeScanBarcodes;

  /// No description provided for @fridgeTypeProducts.
  ///
  /// In en, this message translates to:
  /// **'Type products'**
  String get fridgeTypeProducts;

  /// No description provided for @fridgeSelected.
  ///
  /// In en, this message translates to:
  /// **'{n} selected'**
  String fridgeSelected(int n);

  /// No description provided for @fridgeMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get fridgeMoveTo;

  /// No description provided for @fridgeFindRecipes.
  ///
  /// In en, this message translates to:
  /// **'Find recipes'**
  String get fridgeFindRecipes;

  /// No description provided for @fridgeRemoved.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 product removed} other{{n} products removed}}'**
  String fridgeRemoved(int n);

  /// No description provided for @fridgeItemName.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get fridgeItemName;

  /// No description provided for @fridgeItemGrams.
  ///
  /// In en, this message translates to:
  /// **'Amount in {unit} (optional)'**
  String fridgeItemGrams(String unit);

  /// No description provided for @fridgeItemExpires.
  ///
  /// In en, this message translates to:
  /// **'Best before'**
  String get fridgeItemExpires;

  /// No description provided for @fridgeItemNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get fridgeItemNoDate;

  /// No description provided for @fridgeEditItem.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get fridgeEditItem;

  /// No description provided for @fridgeAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add products'**
  String get fridgeAddTitle;

  /// No description provided for @fridgeQuickListLabel.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get fridgeQuickListLabel;

  /// No description provided for @fridgeQuickListHint.
  ///
  /// In en, this message translates to:
  /// **'eggs, 2 tomatoes, 500g minced meat, feta'**
  String get fridgeQuickListHint;

  /// No description provided for @fridgeQuickListHelp.
  ///
  /// In en, this message translates to:
  /// **'Separate products with commas or new lines. Amounts in g, kg, ml, oz or lb are kept.'**
  String get fridgeQuickListHelp;

  /// No description provided for @fridgeAddCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Add} =1{Add 1 product} other{Add {n} products}}'**
  String fridgeAddCount(int n);

  /// No description provided for @fridgeSearchDatabase.
  ///
  /// In en, this message translates to:
  /// **'Search the food database'**
  String get fridgeSearchDatabase;

  /// No description provided for @fridgeAdded.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 product added} other{{n} products added}}'**
  String fridgeAdded(int n);

  /// No description provided for @fridgeAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to'**
  String get fridgeAddTo;

  /// No description provided for @fridgeScanAdded.
  ///
  /// In en, this message translates to:
  /// **'Added: {name}'**
  String fridgeScanAdded(String name);

  /// No description provided for @fridgeScanUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown product {code}'**
  String fridgeScanUnknown(String code);

  /// No description provided for @fridgeScanUnknownAdded.
  ///
  /// In en, this message translates to:
  /// **'Unknown product added. Rename it in the fridge list.'**
  String get fridgeScanUnknownAdded;

  /// No description provided for @fridgeScanCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Scan products one after another} =1{1 product added} other{{n} products added}}'**
  String fridgeScanCount(int n);

  /// No description provided for @fridgeScanDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get fridgeScanDone;

  /// No description provided for @fridgeScanPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan your fridge'**
  String get fridgeScanPhotoTitle;

  /// No description provided for @fridgeScanPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Take up to 4 photos of your open fridge, a shelf or groceries on the table.'**
  String get fridgeScanPhotoHint;

  /// No description provided for @fridgeScanPhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Find products'**
  String get fridgeScanPhotoButton;

  /// No description provided for @fridgeScanPhotoWorking.
  ///
  /// In en, this message translates to:
  /// **'Looking for food…'**
  String get fridgeScanPhotoWorking;

  /// No description provided for @fridgeScanNothing.
  ///
  /// In en, this message translates to:
  /// **'No food recognised. Try a closer, well-lit photo.'**
  String get fridgeScanNothing;

  /// No description provided for @fridgeScanReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check what was found'**
  String get fridgeScanReviewTitle;

  /// No description provided for @fridgeAlreadyInFridge.
  ///
  /// In en, this message translates to:
  /// **'already at home'**
  String get fridgeAlreadyInFridge;

  /// No description provided for @fridgeNeedsApiKey.
  ///
  /// In en, this message translates to:
  /// **'Photo scan and new recipe ideas need a Gemini API key (Settings). Everything else works offline.'**
  String get fridgeNeedsApiKey;

  /// No description provided for @cookFindIngredientsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to leave a product out, long-press to make it a must-use.'**
  String get cookFindIngredientsHint;

  /// No description provided for @cookFindFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get cookFindFilters;

  /// No description provided for @cookFindMaxKcal.
  ///
  /// In en, this message translates to:
  /// **'Max. {unit} per serving'**
  String cookFindMaxKcal(String unit);

  /// No description provided for @cookFindFitsToday.
  ///
  /// In en, this message translates to:
  /// **'Fits today (≤ {energy})'**
  String cookFindFitsToday(String energy);

  /// No description provided for @cookFindAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get cookFindAny;

  /// No description provided for @cookFindMaxTime.
  ///
  /// In en, this message translates to:
  /// **'Max. time'**
  String get cookFindMaxTime;

  /// No description provided for @cookFindMealType.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get cookFindMealType;

  /// No description provided for @cookFindFromCookbook.
  ///
  /// In en, this message translates to:
  /// **'From your cookbook'**
  String get cookFindFromCookbook;

  /// No description provided for @cookFindHaveOf.
  ///
  /// In en, this message translates to:
  /// **'You have {have} of {total}'**
  String cookFindHaveOf(int have, int total);

  /// No description provided for @cookFindLow.
  ///
  /// In en, this message translates to:
  /// **'{name} (low)'**
  String cookFindLow(String name);

  /// No description provided for @cookFindMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get cookFindMissing;

  /// No description provided for @cookFindNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No recipe in your cookbook fits well yet.'**
  String get cookFindNoMatches;

  /// No description provided for @cookFindEmptyCookbook.
  ///
  /// In en, this message translates to:
  /// **'Save or import recipes to see matches here.'**
  String get cookFindEmptyCookbook;

  /// No description provided for @cookFindNewIdeas.
  ///
  /// In en, this message translates to:
  /// **'Get new ideas'**
  String get cookFindNewIdeas;

  /// No description provided for @cookFindNewIdeasHint.
  ///
  /// In en, this message translates to:
  /// **'Asks Gemini for 3–5 recipes that use your selection.'**
  String get cookFindNewIdeasHint;

  /// No description provided for @cookFindIdeas.
  ///
  /// In en, this message translates to:
  /// **'New ideas'**
  String get cookFindIdeas;

  /// No description provided for @cookFindSave.
  ///
  /// In en, this message translates to:
  /// **'Save to cookbook'**
  String get cookFindSave;

  /// No description provided for @cookFindCookNow.
  ///
  /// In en, this message translates to:
  /// **'Cook now'**
  String get cookFindCookNow;

  /// No description provided for @cookFindNothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Select at least one product.'**
  String get cookFindNothingSelected;

  /// No description provided for @cookFindNoIdeas.
  ///
  /// In en, this message translates to:
  /// **'No ideas came back. Try again with more products.'**
  String get cookFindNoIdeas;

  /// No description provided for @dietVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get dietVegetarian;

  /// No description provided for @dietVegan.
  ///
  /// In en, this message translates to:
  /// **'Vegan'**
  String get dietVegan;

  /// No description provided for @dietNoPork.
  ///
  /// In en, this message translates to:
  /// **'No pork'**
  String get dietNoPork;

  /// No description provided for @dietGlutenFree.
  ///
  /// In en, this message translates to:
  /// **'Gluten-free'**
  String get dietGlutenFree;

  /// No description provided for @settingsSectionKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get settingsSectionKitchen;

  /// No description provided for @settingsStaples.
  ///
  /// In en, this message translates to:
  /// **'Staples I always have'**
  String get settingsStaples;

  /// No description provided for @settingsStaplesHint.
  ///
  /// In en, this message translates to:
  /// **'These don\'t need to be in the fridge list; recipes using them still count as cookable.'**
  String get settingsStaplesHint;

  /// No description provided for @settingsAddStaple.
  ///
  /// In en, this message translates to:
  /// **'Add a staple'**
  String get settingsAddStaple;

  /// No description provided for @settingsDiet.
  ///
  /// In en, this message translates to:
  /// **'Diet for new recipe ideas'**
  String get settingsDiet;

  /// No description provided for @settingsAutoDeduct.
  ///
  /// In en, this message translates to:
  /// **'Update the fridge after cooking'**
  String get settingsAutoDeduct;

  /// No description provided for @deductTitle.
  ///
  /// In en, this message translates to:
  /// **'Update your fridge?'**
  String get deductTitle;

  /// No description provided for @deductBody.
  ///
  /// In en, this message translates to:
  /// **'These products went into the dish.'**
  String get deductBody;

  /// No description provided for @deductUsedUp.
  ///
  /// In en, this message translates to:
  /// **'Used up'**
  String get deductUsedUp;

  /// No description provided for @deductStillSome.
  ///
  /// In en, this message translates to:
  /// **'Still have some'**
  String get deductStillSome;

  /// No description provided for @deductLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get deductLeft;

  /// No description provided for @deductDontAsk.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask again'**
  String get deductDontAsk;

  /// No description provided for @deductSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get deductSkip;

  /// No description provided for @deductUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get deductUpdate;

  /// No description provided for @settingsSectionUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get settingsSectionUnits;

  /// No description provided for @settingsUnitWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get settingsUnitWeight;

  /// No description provided for @settingsUnitEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get settingsUnitEnergy;

  /// No description provided for @settingsUnitLength.
  ///
  /// In en, this message translates to:
  /// **'Utensil length'**
  String get settingsUnitLength;

  /// No description provided for @settingsUnitPreview.
  ///
  /// In en, this message translates to:
  /// **'Example: {example}'**
  String settingsUnitPreview(String example);

  /// No description provided for @settingsKitchenMeasures.
  ///
  /// In en, this message translates to:
  /// **'Kitchen measures'**
  String get settingsKitchenMeasures;

  /// No description provided for @settingsKitchenMeasuresHint.
  ///
  /// In en, this message translates to:
  /// **'Pieces, spoons and cups for recipes and the fridge'**
  String get settingsKitchenMeasuresHint;

  /// No description provided for @measurePcs.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get measurePcs;

  /// No description provided for @measureTsp.
  ///
  /// In en, this message translates to:
  /// **'tsp'**
  String get measureTsp;

  /// No description provided for @measureTbsp.
  ///
  /// In en, this message translates to:
  /// **'tbsp'**
  String get measureTbsp;

  /// No description provided for @measureCup.
  ///
  /// In en, this message translates to:
  /// **'cup'**
  String get measureCup;

  /// No description provided for @measureMl.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get measureMl;

  /// No description provided for @measurePinch.
  ///
  /// In en, this message translates to:
  /// **'pinch'**
  String get measurePinch;

  /// No description provided for @measureAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get measureAmount;

  /// No description provided for @measureUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get measureUnit;

  /// No description provided for @measureOneUnit.
  ///
  /// In en, this message translates to:
  /// **'1 {unit} ≈'**
  String measureOneUnit(String unit);

  /// No description provided for @measureTotal.
  ///
  /// In en, this message translates to:
  /// **'≈ {weight}'**
  String measureTotal(String weight);

  /// No description provided for @measureNeedsWeight.
  ///
  /// In en, this message translates to:
  /// **'How much does 1 {unit} weigh?'**
  String measureNeedsWeight(String unit);

  /// No description provided for @measureMissingOnSave.
  ///
  /// In en, this message translates to:
  /// **'Enter how much one measure weighs for: {names}'**
  String measureMissingOnSave(String names);

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpTitle;

  /// No description provided for @helpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Help for this screen'**
  String get helpTooltip;

  /// No description provided for @helpOpenInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get helpOpenInBrowser;

  /// No description provided for @helpLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the help pages.'**
  String get helpLoadError;

  /// No description provided for @settingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsHelp;

  /// No description provided for @settingsHelpHint.
  ///
  /// In en, this message translates to:
  /// **'How each screen works, privacy and FAQ'**
  String get settingsHelpHint;

  /// Snackbar after long-pressing the version line at the bottom of Settings
  ///
  /// In en, this message translates to:
  /// **'Version copied'**
  String get settingsVersionCopied;

  /// Settings entry and screen title: the food databases the app uses, with credits and licences
  ///
  /// In en, this message translates to:
  /// **'Data sources'**
  String get settingsDataSources;

  /// No description provided for @settingsDataSourcesHint.
  ///
  /// In en, this message translates to:
  /// **'Food databases, credits and licences'**
  String get settingsDataSourcesHint;

  /// No description provided for @sourcesIntro.
  ///
  /// In en, this message translates to:
  /// **'Calorie values come from these databases. All except Open Food Facts are built into the app and work offline; Open Food Facts is looked up online when you scan a barcode.'**
  String get sourcesIntro;

  /// No description provided for @sourcesBlsUse.
  ///
  /// In en, this message translates to:
  /// **'Dishes and German foods in photo estimates and recipe imports, and the ingredient search.'**
  String get sourcesBlsUse;

  /// No description provided for @sourcesUsdaUse.
  ///
  /// In en, this message translates to:
  /// **'Single foods in photo estimates and recipe imports.'**
  String get sourcesUsdaUse;

  /// No description provided for @sourcesSfcdUse.
  ///
  /// In en, this message translates to:
  /// **'The ingredient search.'**
  String get sourcesSfcdUse;

  /// No description provided for @sourcesOffUse.
  ///
  /// In en, this message translates to:
  /// **'Products found by barcode.'**
  String get sourcesOffUse;

  /// No description provided for @sourcesAdapted.
  ///
  /// In en, this message translates to:
  /// **'Adapted for the app: only energy and macronutrients are included.'**
  String get sourcesAdapted;

  /// No description provided for @sourcesWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get sourcesWebsite;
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
