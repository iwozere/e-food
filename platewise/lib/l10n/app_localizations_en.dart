// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Platewise';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionClose => 'Close';

  @override
  String get actionCopy => 'Copy';

  @override
  String get actionDetails => 'Details';

  @override
  String get actionRestore => 'Restore';

  @override
  String get actionOk => 'OK';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionView => 'View';

  @override
  String commonError(String error) {
    return 'Error: $error';
  }

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get sourceBarcode => 'Barcode';

  @override
  String get sourceDish => 'Cooked dish';

  @override
  String get mealTypeHeader => 'MEAL TYPE';

  @override
  String get confHigh => 'High';

  @override
  String get confMedium => 'Medium';

  @override
  String get confLow => 'Low';

  @override
  String get navSettings => 'Settings';

  @override
  String get navHistory => 'History';

  @override
  String get resultsTitle => 'Analysis Results';

  @override
  String get resultsAddItem => 'Add item';

  @override
  String get resultsUtensilWarning =>
      'Utensil not clearly visible — estimates may be less accurate.';

  @override
  String get resultsScaleConfidence => 'Scale confidence';

  @override
  String get resultsScaleConfidenceBody =>
      'High: utensil clearly visible and unobstructed.\nMedium: utensil partially visible or at an angle.\nLow: utensil barely visible — portion sizes may be inaccurate.';

  @override
  String resultsScaleConfidenceLabel(String level) {
    return 'Scale confidence: $level';
  }

  @override
  String get resultsLowConfidenceNudge =>
      'Low scale confidence — portion sizes may be off. For a better estimate, retake with the whole utensil flat and fully in frame.';

  @override
  String get resultsRetake => 'Retake';

  @override
  String get resultsNotesLabel => 'Notes (optional)';

  @override
  String get resultsNotesHint => 'e.g. post-run, cheat day';

  @override
  String get resultsSaveMeal => 'Save meal';

  @override
  String get ingredientNameLabel => 'Food item';

  @override
  String get ingredientEdited => 'edited';

  @override
  String get ingredientAiValueTooltip =>
      'Calorie value from AI (no match in the food databases)';

  @override
  String get ingredientRemove => 'Remove item';

  @override
  String ingredientWeight(String unit) {
    return 'Weight ($unit)';
  }

  @override
  String ingredientKcalPer100g(String unit) {
    return 'Energy ($unit)';
  }

  @override
  String get ingredientMacros => 'Macros (per 100g)';

  @override
  String get ingredientProtein => 'Protein (g)';

  @override
  String get ingredientCarbs => 'Carbs (g)';

  @override
  String get ingredientFat => 'Fat (g)';

  @override
  String get ingredientIncrease => 'Increase weight by 10g';

  @override
  String get ingredientDecrease => 'Decrease weight by 10g';

  @override
  String get captureAnalysing => 'Analysing…';

  @override
  String get captureHint => 'Place utensil beside the plate as scale';

  @override
  String get captureScanBarcode => 'Scan barcode';

  @override
  String get captureTakePhoto => 'Take photo';

  @override
  String get capturePickFromGallery => 'Pick from gallery';

  @override
  String get captureGallery => 'Gallery';

  @override
  String get capturePlate => 'Plate';

  @override
  String get captureLoggedToday => 'Logged today';

  @override
  String captureMealLogged(String name) {
    return '$name logged';
  }

  @override
  String get captureNoCamera => 'No camera available on this device.';

  @override
  String captureCameraFailed(String error) {
    return 'Camera failed to start: $error';
  }

  @override
  String get captureTimedOut => 'Request timed out — save photo for later?';

  @override
  String get captureRateLimit => 'Rate limit reached — save photo for later?';

  @override
  String get captureOverloaded =>
      'Gemini is unavailable right now — save photo for later?';

  @override
  String get captureOffline => 'No connection — save photo for later?';

  @override
  String get captureNoContent =>
      'Gemini could not analyse this photo — please try another one.';

  @override
  String captureApiError(int code) {
    return 'API error ($code).';
  }

  @override
  String get captureResponseCutOff =>
      'Response was cut off — please retake the photo.';

  @override
  String get captureCouldNotRead =>
      'Could not read results — please retake the photo.';

  @override
  String get captureUnexpectedError => 'An unexpected error occurred.';

  @override
  String get captureSaveForLater => 'Save for later';

  @override
  String get capturePhotoSaved =>
      'Photo saved — analyze it any time from History.';

  @override
  String get captureApiKeyMissing => 'Gemini API key missing or invalid.';

  @override
  String get captureErrorDetail => 'Error detail';

  @override
  String get captureCopied => 'Copied to clipboard';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionCapture => 'Capture';

  @override
  String get settingsFork => 'Fork';

  @override
  String get settingsKnife => 'Knife';

  @override
  String get settingsSpoon => 'Spoon';

  @override
  String get settingsDailyGoal => 'Daily calorie goal';

  @override
  String settingsGoalKcal(String unit) {
    return 'Goal ($unit)';
  }

  @override
  String get settingsAiModel => 'AI Model';

  @override
  String get settingsActive => 'Active';

  @override
  String get settingsApiKeyLabel => 'Gemini API Key';

  @override
  String get settingsSaveKey => 'Save key';

  @override
  String get settingsApiKeyHintPrefix =>
      'Free — no credit card needed. Sign in with a Google account at ';

  @override
  String get settingsGoogleAiStudio => 'Google AI Studio';

  @override
  String get settingsApiKeyHintSuffix =>
      ', then tap Get API key → Create API key.';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsCalculating => 'Calculating…';

  @override
  String settingsStorageSummary(String db, String photos) {
    return '$db DB · $photos photos';
  }

  @override
  String get settingsExportCsv => 'Export to CSV';

  @override
  String get settingsCreateBackup => 'Create backup';

  @override
  String get settingsRestoreBackup => 'Restore from backup';

  @override
  String get settingsClearHistory => 'Clear all history';

  @override
  String get settingsApiKeyRemoved => 'API key removed';

  @override
  String get settingsApiKeySaved => 'API key saved and verified ✓';

  @override
  String get settingsApiKeyInvalid =>
      'Invalid API key — not saved. Check and try again.';

  @override
  String get settingsApiKeySavedNoVerify =>
      'Key saved (could not verify — no internet)';

  @override
  String settingsBackupFailed(String error) {
    return 'Backup failed: $error';
  }

  @override
  String get settingsRestoreTitle => 'Restore backup?';

  @override
  String get settingsRestoreBody =>
      'This will replace all current data with the backup. The app will reload automatically.';

  @override
  String get settingsBackupRestored => 'Backup restored.';

  @override
  String settingsRestoreFailed(String error) {
    return 'Restore failed: $error';
  }

  @override
  String settingsExportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String get settingsClearTitle => 'Clear all history?';

  @override
  String get settingsClearBody =>
      'All meals and photos will be permanently deleted.';

  @override
  String get settingsDeleteAll => 'Delete all';

  @override
  String get settingsHistoryCleared => 'History cleared.';

  @override
  String get historyTitle => 'Meal History';

  @override
  String get historyStarred => 'Starred';

  @override
  String get historySearchHint => 'Search meals…';

  @override
  String get historyGoalLine => 'Goal';

  @override
  String get historyToday => 'Today';

  @override
  String historyDayTotal(String total, String goal) {
    return '$total / $goal';
  }

  @override
  String get historyDeleteTitle => 'Delete meal?';

  @override
  String get historyDeleteBody =>
      'This will permanently delete the meal and its photo.';

  @override
  String get historyMealDeleted => 'Meal deleted';

  @override
  String get historyPending => 'Pending — not yet analyzed';

  @override
  String get historyStar => 'Star meal';

  @override
  String get historyUnstar => 'Unstar meal';

  @override
  String get historyCopyToToday => 'Copy to today';

  @override
  String historyCopiedToToday(String name) {
    return 'Copied $name to today';
  }

  @override
  String get historyMealFallback => 'Meal';

  @override
  String get historyEmptyTitle => 'No meals yet';

  @override
  String get historyEmptySubtitle => 'Take a photo to log your first meal';

  @override
  String get utensilFork => 'Fork';

  @override
  String get utensilKnife => 'Knife';

  @override
  String get utensilSpoon => 'Spoon';

  @override
  String get macros => 'Macros';

  @override
  String get macroProtein => 'Protein';

  @override
  String get macroCarbs => 'Carbs';

  @override
  String get macroFat => 'Fat';

  @override
  String get macroAbbrevProtein => 'P';

  @override
  String get macroAbbrevCarbs => 'C';

  @override
  String get macroAbbrevFat => 'F';

  @override
  String get mealDetailTitle => 'Meal Detail';

  @override
  String get mealDetailPendingTitle => 'Pending Meal';

  @override
  String get mealDetailEditMeal => 'Edit meal';

  @override
  String get mealDetailNotFound => 'Meal not found';

  @override
  String get mealDetailApiKeyMissing => 'Gemini API key missing.';

  @override
  String get mealDetailRateLimit =>
      'Rate limit reached — try again in a minute.';

  @override
  String get mealDetailOverloaded =>
      'Gemini is overloaded — try again in a moment.';

  @override
  String get mealDetailKeyInvalid => 'API key invalid — check Settings.';

  @override
  String mealDetailAnalysisFailed(String error) {
    return 'Analysis failed: $error';
  }

  @override
  String get mealDetailPendingBody =>
      'This photo was saved but not yet analyzed.';

  @override
  String get mealDetailAnalyzing => 'Analyzing…';

  @override
  String get mealDetailAnalyzeNow => 'Analyze now';

  @override
  String mealDetailConf(String level) {
    return 'Conf: $level';
  }

  @override
  String get mealDetailIngredients => 'Ingredients';

  @override
  String get mealDetailIngredientsFromDish => 'Ingredients (from cooked dish)';

  @override
  String mealDetailItemSubtitle(String weight, String density) {
    return '$weight · $density';
  }

  @override
  String get mealDetailDishMeal => 'Cooked dish portion';

  @override
  String mealDetailPortion(String weight) {
    return '$weight portion';
  }

  @override
  String get mealDetailGoToDish => 'Go to dish';

  @override
  String get mealDetailEditDish => 'Edit dish';

  @override
  String get mealEditTitle => 'Edit meal';

  @override
  String get mealEditNewItem => 'New item';

  @override
  String get mealEditSaveChanges => 'Save changes';

  @override
  String get insightsTitle => 'Insights';

  @override
  String get insightsCurrentStreak => 'Current streak';

  @override
  String get insightsNoStreak => 'No streak yet';

  @override
  String insightsStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get insightsAvgIntake => 'AVERAGE DAILY INTAKE';

  @override
  String get insightsLast7 => 'Last 7 days';

  @override
  String get insightsLast30 => 'Last 30 days';

  @override
  String get insightsAvgMacros => 'AVERAGE DAILY MACROS';

  @override
  String get insightsThisWeek => 'THIS WEEK';

  @override
  String get insightsDaysLogged => 'Days logged';

  @override
  String get insightsOverGoal => 'Over goal';

  @override
  String insightsOutOf7(int n) {
    return '$n / 7';
  }

  @override
  String get insightsTopMeals => 'MOST LOGGED MEALS';

  @override
  String insightsCount(int count) {
    return '$count×';
  }

  @override
  String insightsApproxKcal(String energy) {
    return '~$energy';
  }

  @override
  String get dishesTitle => 'Cooked dishes';

  @override
  String dishesCardSubtitle(String density, String weight) {
    return '$density · $weight';
  }

  @override
  String get dishesDuplicate => 'Duplicate';

  @override
  String dishesCopySuffix(String name) {
    return '$name (copy)';
  }

  @override
  String get dishesDeleteTitle => 'Delete cooked dish?';

  @override
  String dishesDeleteBody(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get dishesEmptyTitle => 'No cooked dishes yet';

  @override
  String get dishesEmptySubtitle => 'Tap + to add a dish you cooked';

  @override
  String get dishesNew => 'New cooked dish';

  @override
  String get dishDetailFallbackTitle => 'Cooked dish';

  @override
  String get dishDetailNotFound => 'Cooked dish not found';

  @override
  String dishYield(String weight) {
    return 'Yield: $weight';
  }

  @override
  String get dishLogPortion => 'Log a portion';

  @override
  String get logPortionQuestion => 'How much did you eat?';

  @override
  String get logPortionLogMeal => 'Log meal';

  @override
  String get barcodeScanError => 'Could not read barcode — try again';

  @override
  String get barcodeScanHint => 'Point at the barcode on the package';

  @override
  String barcodeTitle(String code) {
    return 'Barcode: $code';
  }

  @override
  String get barcodeProductFallback => 'Product';

  @override
  String get barcodeProductName => 'Product name';

  @override
  String barcodePack(String value) {
    return 'Pack: $value';
  }

  @override
  String get barcodeHowMuch => 'How much did you have?';

  @override
  String barcodeTotal(String energy) {
    return 'Total: $energy';
  }

  @override
  String get barcodeLogMeal => 'Log this meal';

  @override
  String get barcodeAddToDish => 'Add to cooked dish';

  @override
  String get barcodeAddMoreItems => 'Add more items';

  @override
  String barcodeLoggedSnack(String name, String energy) {
    return '$name logged ($energy)';
  }

  @override
  String get barcodeNutritionHeader => 'Nutrition per 100 g / 100 ml';

  @override
  String barcodeEnergy(String unit) {
    return 'Energy ($unit)';
  }

  @override
  String get barcodeEnterManually => 'Enter manually';

  @override
  String get barcodeNotFoundTitle => 'Product not found';

  @override
  String get barcodeDbUnreachable => 'Could not reach product database.';

  @override
  String barcodeNoProduct(String code) {
    return 'No product found for barcode $code.';
  }

  @override
  String get barcodeContribute => 'Contribute to Open Food Facts';

  @override
  String get barcodeNameRequired => 'Product name is required';

  @override
  String get barcodeProductNameStar => 'Product name *';

  @override
  String barcodeKcalPer100(String unit) {
    return '$unit per 100 g';
  }

  @override
  String barcodeZeroKcalWarning(String unit) {
    return 'Logged with 0 $unit — you can edit it later.';
  }

  @override
  String get builderTitle => 'Build meal';

  @override
  String get builderAddItemFirst => 'Add at least one item first';

  @override
  String get builderEmpty => 'No items yet — scan a barcode or add manually';

  @override
  String get builderAddManually => 'Add manually';

  @override
  String builderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String builderTotalKcal(String energy) {
    return '$energy total';
  }

  @override
  String get editorNameRequired => 'Dish name is required';

  @override
  String get editorYieldError => 'Yield must be greater than 0';

  @override
  String get editorDishName => 'Dish name *';

  @override
  String editorYieldLabel(String unit) {
    return 'Yield ($unit) *';
  }

  @override
  String get editorYieldHint => 'Weigh the finished dish';

  @override
  String get editorScale => 'Scale';

  @override
  String get editorNoIngredients => 'No ingredients yet';

  @override
  String get editorIngredientLabel => 'Ingredient';

  @override
  String get editorChooseGallery => 'Choose from gallery';

  @override
  String get editorAddPhoto => 'Add photo (optional)';

  @override
  String editorTotalKcal(String energy) {
    return 'Total: $energy';
  }

  @override
  String editorPer100(String basis, String energy) {
    return 'Per $basis: $energy';
  }

  @override
  String editorPer100Unknown(String basis, String unit) {
    return 'Per $basis: — $unit';
  }

  @override
  String get editorSearchHint => 'Search food database…';

  @override
  String get editorNoResults => 'No results found';

  @override
  String get privacyTitle => 'Before you start';

  @override
  String get privacyBody =>
      'Platewise sends each photo you analyse to Google\'s Gemini API to estimate calories. Photos and meal data are otherwise stored only on this device. You can review this any time in Settings.';

  @override
  String get privacyAccept => 'Got it';

  @override
  String get navLog => 'Log';

  @override
  String get navKitchen => 'Kitchen';

  @override
  String get navInsights => 'Insights';

  @override
  String get kitchenTitle => 'Kitchen';

  @override
  String get kitchenSegmentRecipes => 'Recipes';

  @override
  String get ingredientEstimatedBadge => 'estimate';

  @override
  String get cookThisButton => 'Cook this';

  @override
  String get cookThisTitle => 'Cook this';

  @override
  String get cookThisHint =>
      'Adjust the amounts to what you actually used, then weigh the finished dish.';

  @override
  String cookThisExpectedYield(String weight) {
    return 'Last time ≈ $weight. Please weigh it.';
  }

  @override
  String dishCookedFromRecipe(String date) {
    return 'Cooked $date from the recipe';
  }

  @override
  String get barcodeAddTo => 'Add to…';

  @override
  String get addToExistingRecipe => 'Existing recipe';

  @override
  String get cookbookNew => 'New recipe';

  @override
  String get cookbookEdit => 'Edit recipe';

  @override
  String get cookbookReviewTitle => 'Check imported recipe';

  @override
  String get cookbookImportLink => 'Import from link';

  @override
  String get cookbookImportPhoto => 'Import from photo';

  @override
  String get cookbookImportText => 'Paste recipe text';

  @override
  String get cookbookSearchHint => 'Search recipes or ingredients';

  @override
  String get cookbookSort => 'Sort';

  @override
  String get cookbookSortRecent => 'Recently changed';

  @override
  String get cookbookSortName => 'Name';

  @override
  String get cookbookSortKcal => 'Calories per serving';

  @override
  String cookbookKcalPerServing(String energy) {
    return '$energy / serving';
  }

  @override
  String cookbookServings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count servings',
      one: '1 serving',
    );
    return '$_temp0';
  }

  @override
  String cookbookMinutes(int min) {
    return '$min min';
  }

  @override
  String get cookbookDeleteTitle => 'Delete recipe?';

  @override
  String get cookbookEmptyTitle => 'No recipes yet';

  @override
  String get cookbookEmptySubtitle =>
      'Add your own, or import one from a link, a cookbook photo or copied text.';

  @override
  String get cookbookAddFirst => 'Add a recipe';

  @override
  String get cookbookFavorite => 'Favourite';

  @override
  String get cookbookNotFound => 'Recipe not found';

  @override
  String cookbookEstimatedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ingredients have estimated calories. Check them in Edit.',
      one: '1 ingredient has estimated calories. Check it in Edit.',
    );
    return '$_temp0';
  }

  @override
  String cookbookReviewEstimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ingredients have AI-estimated calories (highlighted). Check them or search the database instead.',
      one:
          '1 ingredient has AI-estimated calories (highlighted). Check it or search the database instead.',
    );
    return '$_temp0';
  }

  @override
  String get cookbookSteps => 'Steps';

  @override
  String get cookbookServingsLabel => 'Servings';

  @override
  String get cookbookServingsHint =>
      'How many servings the amounts below make.';

  @override
  String cookbookPerServing(String macros) {
    return 'Per serving: $macros';
  }

  @override
  String cookbookTotal(String energy, String weight) {
    return 'Whole recipe: $energy · $weight raw';
  }

  @override
  String get cookbookOptional => 'optional';

  @override
  String get cookbookNameRequired => 'Recipe name is required';

  @override
  String get cookbookIngredientsRequired => 'Add at least one ingredient';

  @override
  String get cookbookNameLabel => 'Recipe name *';

  @override
  String get cookbookPrepMinutes => 'Prep time';

  @override
  String get cookbookCookMinutes => 'Cook time';

  @override
  String get cookbookTagsLabel => 'Tags';

  @override
  String get cookbookTagsHint => 'dinner, vegetarian, quick';

  @override
  String get cookbookDescriptionLabel => 'Description';

  @override
  String get cookbookSearchInstead => 'Search the database instead';

  @override
  String get cookbookStepHint => 'Describe this step';

  @override
  String get importLinkHint =>
      'Paste the link of a recipe page. Most recipe sites work without AI; others are read with Gemini.';

  @override
  String get importLinkLabel => 'Recipe link';

  @override
  String importPhotoHint(int count) {
    return 'Take or choose up to $count photos of a recipe: cookbook pages, cards or screenshots.';
  }

  @override
  String get importTextHint =>
      'Paste a recipe from a message, a note or a website.';

  @override
  String get importTextPlaceholder => 'Ingredients and steps…';

  @override
  String get importButton => 'Import';

  @override
  String get importReading => 'Reading recipe…';

  @override
  String get importReadingHint =>
      'Converting ingredients to grams and looking up calories. This can take up to a minute.';

  @override
  String get importDuplicateTitle => 'Already imported';

  @override
  String get importDuplicateBody =>
      'A recipe from this link is already in your cookbook.';

  @override
  String get importOpenExisting => 'Open it';

  @override
  String get importAgain => 'Import again';

  @override
  String get importPasteInstead => 'Paste the text instead';

  @override
  String get importErrorNetwork =>
      'Couldn\'t load this page. Check the link and your connection.';

  @override
  String get importErrorNoRecipe => 'No recipe found here.';

  @override
  String get importErrorNoRecipePhoto =>
      'No recipe text found. To log a meal, use the camera on the Log tab.';

  @override
  String get importErrorNoKey =>
      'This needs a Gemini API key. Add one in Settings.';

  @override
  String get importErrorAi =>
      'Gemini couldn\'t read the recipe. Please try again.';

  @override
  String get sourceRecipe => 'Recipe';

  @override
  String get logServingButton => 'Log a serving';

  @override
  String get logServingQuestion => 'How many servings did you eat?';

  @override
  String mealDetailServings(String count) {
    return '$count × serving';
  }

  @override
  String get mealDetailIngredientsAsLogged => 'Ingredients (as logged)';

  @override
  String get mealDetailGoToRecipe => 'Go to recipe';

  @override
  String get mealDetailRecipeDeleted => 'The recipe has been deleted.';

  @override
  String mealDetailCookedFromRecipe(String date, String recipe) {
    return 'Cooked $date from $recipe';
  }

  @override
  String get dishSaveAsRecipe => 'Save as recipe';

  @override
  String get dishSaveAsRecipeQuestion =>
      'How many servings did this batch make?';

  @override
  String get dishSavedAsRecipe => 'Saved as recipe';

  @override
  String get cookStart => 'Start cooking';

  @override
  String get cookModeTooltip => 'Cook mode';

  @override
  String cookStepOf(int n, int total) {
    return 'Step $n of $total';
  }

  @override
  String cookStartTimer(String time) {
    return 'Start timer · $time';
  }

  @override
  String cookTimerLabel(int n, String time) {
    return 'Step $n · $time';
  }

  @override
  String cookTimerDone(int n) {
    return 'Step $n · done!';
  }

  @override
  String get cookTimerStop => 'Stop timer';

  @override
  String cookTimerNotificationTitle(String recipe) {
    return '$recipe: timer done';
  }

  @override
  String cookTimerNotificationBody(int n) {
    return 'Step $n is ready.';
  }

  @override
  String get cookTimerChannel => 'Cooking timers';

  @override
  String get cookBack => 'Back';

  @override
  String get cookNext => 'Next';

  @override
  String get cookDoneWeigh => 'Done — weigh the dish';

  @override
  String get cookNoSteps =>
      'This recipe has no steps. Check the ingredients, then weigh the dish when it is ready.';

  @override
  String get cookLeaveTitle => 'Leave cook mode?';

  @override
  String get cookLeaveBody => 'Running timers will be stopped.';

  @override
  String get cookLeave => 'Leave';

  @override
  String get kitchenSegmentFridge => 'Fridge';

  @override
  String get fridgeEmptyTitle => 'Your fridge is empty';

  @override
  String get fridgeEmptyBody =>
      'Add products by scanning a photo of your fridge, scanning barcodes or typing a list. Then see what you can cook.';

  @override
  String get fridgeLocationFridge => 'Fridge';

  @override
  String get fridgeLocationFreezer => 'Freezer';

  @override
  String get fridgeLocationPantry => 'Pantry';

  @override
  String get fridgeSome => 'some';

  @override
  String get fridgeExpired => 'expired';

  @override
  String get fridgeExpiresToday => 'today';

  @override
  String fridgeExpiresInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get fridgeWhatCanICook => 'What can I cook?';

  @override
  String get fridgeScanPhoto => 'Scan photo';

  @override
  String get fridgeScanBarcodes => 'Scan barcodes';

  @override
  String get fridgeTypeProducts => 'Type products';

  @override
  String fridgeSelected(int n) {
    return '$n selected';
  }

  @override
  String get fridgeMoveTo => 'Move to…';

  @override
  String get fridgeFindRecipes => 'Find recipes';

  @override
  String fridgeRemoved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products removed',
      one: '1 product removed',
    );
    return '$_temp0';
  }

  @override
  String get fridgeItemName => 'Product';

  @override
  String fridgeItemGrams(String unit) {
    return 'Amount in $unit (optional)';
  }

  @override
  String get fridgeItemExpires => 'Best before';

  @override
  String get fridgeItemNoDate => 'No date';

  @override
  String get fridgeEditItem => 'Edit product';

  @override
  String get fridgeAddTitle => 'Add products';

  @override
  String get fridgeQuickListLabel => 'Products';

  @override
  String get fridgeQuickListHint => 'eggs, 2 tomatoes, 500g minced meat, feta';

  @override
  String get fridgeQuickListHelp =>
      'Separate products with commas or new lines. Amounts in g, kg, ml, oz or lb are kept.';

  @override
  String fridgeAddCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Add $n products',
      one: 'Add 1 product',
      zero: 'Add',
    );
    return '$_temp0';
  }

  @override
  String get fridgeSearchDatabase => 'Search the food database';

  @override
  String fridgeAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products added',
      one: '1 product added',
    );
    return '$_temp0';
  }

  @override
  String get fridgeAddTo => 'Add to';

  @override
  String fridgeScanAdded(String name) {
    return 'Added: $name';
  }

  @override
  String fridgeScanUnknown(String code) {
    return 'Unknown product $code';
  }

  @override
  String get fridgeScanUnknownAdded =>
      'Unknown product added. Rename it in the fridge list.';

  @override
  String fridgeScanCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n products added',
      one: '1 product added',
      zero: 'Scan products one after another',
    );
    return '$_temp0';
  }

  @override
  String get fridgeScanDone => 'Done';

  @override
  String get fridgeScanPhotoTitle => 'Scan your fridge';

  @override
  String get fridgeScanPhotoHint =>
      'Take up to 4 photos of your open fridge, a shelf or groceries on the table.';

  @override
  String get fridgeScanPhotoButton => 'Find products';

  @override
  String get fridgeScanPhotoWorking => 'Looking for food…';

  @override
  String get fridgeScanNothing =>
      'No food recognised. Try a closer, well-lit photo.';

  @override
  String get fridgeScanReviewTitle => 'Check what was found';

  @override
  String get fridgeAlreadyInFridge => 'already at home';

  @override
  String get fridgeNeedsApiKey =>
      'Photo scan and new recipe ideas need a Gemini API key (Settings). Everything else works offline.';

  @override
  String get cookFindIngredientsHint =>
      'Tap to leave a product out, long-press to make it a must-use.';

  @override
  String get cookFindFilters => 'Filters';

  @override
  String cookFindMaxKcal(String unit) {
    return 'Max. $unit per serving';
  }

  @override
  String cookFindFitsToday(String energy) {
    return 'Fits today (≤ $energy)';
  }

  @override
  String get cookFindAny => 'Any';

  @override
  String get cookFindMaxTime => 'Max. time';

  @override
  String get cookFindMealType => 'Meal';

  @override
  String get cookFindFromCookbook => 'From your cookbook';

  @override
  String cookFindHaveOf(int have, int total) {
    return 'You have $have of $total';
  }

  @override
  String cookFindLow(String name) {
    return '$name (low)';
  }

  @override
  String get cookFindMissing => 'Missing';

  @override
  String get cookFindNoMatches => 'No recipe in your cookbook fits well yet.';

  @override
  String get cookFindEmptyCookbook =>
      'Save or import recipes to see matches here.';

  @override
  String get cookFindNewIdeas => 'Get new ideas';

  @override
  String get cookFindNewIdeasHint =>
      'Asks Gemini for 3–5 recipes that use your selection.';

  @override
  String get cookFindIdeas => 'New ideas';

  @override
  String get cookFindSave => 'Save to cookbook';

  @override
  String get cookFindCookNow => 'Cook now';

  @override
  String get cookFindNothingSelected => 'Select at least one product.';

  @override
  String get cookFindNoIdeas =>
      'No ideas came back. Try again with more products.';

  @override
  String get dietVegetarian => 'Vegetarian';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietNoPork => 'No pork';

  @override
  String get dietGlutenFree => 'Gluten-free';

  @override
  String get settingsSectionKitchen => 'Kitchen';

  @override
  String get settingsStaples => 'Staples I always have';

  @override
  String get settingsStaplesHint =>
      'These don\'t need to be in the fridge list; recipes using them still count as cookable.';

  @override
  String get settingsAddStaple => 'Add a staple';

  @override
  String get settingsDiet => 'Diet for new recipe ideas';

  @override
  String get settingsAutoDeduct => 'Update the fridge after cooking';

  @override
  String get deductTitle => 'Update your fridge?';

  @override
  String get deductBody => 'These products went into the dish.';

  @override
  String get deductUsedUp => 'Used up';

  @override
  String get deductStillSome => 'Still have some';

  @override
  String get deductLeft => 'Left';

  @override
  String get deductDontAsk => 'Don\'t ask again';

  @override
  String get deductSkip => 'Skip';

  @override
  String get deductUpdate => 'Update';

  @override
  String get settingsSectionUnits => 'Units';

  @override
  String get settingsUnitWeight => 'Weight';

  @override
  String get settingsUnitEnergy => 'Energy';

  @override
  String get settingsUnitLength => 'Utensil length';

  @override
  String settingsUnitPreview(String example) {
    return 'Example: $example';
  }

  @override
  String get settingsKitchenMeasures => 'Kitchen measures';

  @override
  String get settingsKitchenMeasuresHint =>
      'Pieces, spoons and cups for recipes and the fridge';

  @override
  String get measurePcs => 'pcs';

  @override
  String get measureTsp => 'tsp';

  @override
  String get measureTbsp => 'tbsp';

  @override
  String get measureCup => 'cup';

  @override
  String get measureMl => 'ml';

  @override
  String get measurePinch => 'pinch';

  @override
  String get measureAmount => 'Amount';

  @override
  String get measureUnit => 'Unit';

  @override
  String measureOneUnit(String unit) {
    return '1 $unit ≈';
  }

  @override
  String measureTotal(String weight) {
    return '≈ $weight';
  }

  @override
  String measureNeedsWeight(String unit) {
    return 'How much does 1 $unit weigh?';
  }

  @override
  String measureMissingOnSave(String names) {
    return 'Enter how much one measure weighs for: $names';
  }

  @override
  String get helpTitle => 'Help';

  @override
  String get helpTooltip => 'Help for this screen';

  @override
  String get helpOpenInBrowser => 'Open in browser';

  @override
  String get helpLoadError => 'Couldn\'t open the help pages.';

  @override
  String get settingsHelp => 'Help';

  @override
  String get settingsHelpHint => 'How each screen works, privacy and FAQ';

  @override
  String get settingsVersionCopied => 'Version copied';

  @override
  String get settingsDataSources => 'Data sources';

  @override
  String get settingsDataSourcesHint => 'Food databases, credits and licences';

  @override
  String get sourcesIntro =>
      'Calorie values come from these databases. All except Open Food Facts are built into the app and work offline; Open Food Facts is looked up online when you scan a barcode.';

  @override
  String get sourcesBlsUse =>
      'Dishes and German foods in photo estimates and recipe imports, and the ingredient search.';

  @override
  String get sourcesUsdaUse =>
      'Single foods in photo estimates and recipe imports.';

  @override
  String get sourcesSfcdUse => 'The ingredient search.';

  @override
  String get sourcesOffUse => 'Products found by barcode.';

  @override
  String get sourcesAdapted =>
      'Adapted for the app: only energy and macronutrients are included.';

  @override
  String get sourcesWebsite => 'Website';
}
