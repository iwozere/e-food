// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Platewise';

  @override
  String get actionSave => 'Speichern';

  @override
  String get actionCancel => 'Abbrechen';

  @override
  String get actionClose => 'Schließen';

  @override
  String get actionCopy => 'Kopieren';

  @override
  String get actionDetails => 'Details';

  @override
  String get actionRestore => 'Wiederherstellen';

  @override
  String get actionOk => 'OK';

  @override
  String get actionDelete => 'Löschen';

  @override
  String get actionEdit => 'Bearbeiten';

  @override
  String get actionAdd => 'Hinzufügen';

  @override
  String get actionView => 'Ansehen';

  @override
  String commonError(String error) {
    return 'Fehler: $error';
  }

  @override
  String get mealBreakfast => 'Frühstück';

  @override
  String get mealLunch => 'Mittagessen';

  @override
  String get mealDinner => 'Abendessen';

  @override
  String get mealSnack => 'Snack';

  @override
  String get sourceBarcode => 'Barcode';

  @override
  String get sourceDish => 'Gekochtes Gericht';

  @override
  String get mealTypeHeader => 'MAHLZEITTYP';

  @override
  String get confHigh => 'Hoch';

  @override
  String get confMedium => 'Mittel';

  @override
  String get confLow => 'Niedrig';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get navHistory => 'Verlauf';

  @override
  String get resultsTitle => 'Analyseergebnisse';

  @override
  String get resultsAddItem => 'Zutat hinzufügen';

  @override
  String get resultsUtensilWarning =>
      'Besteck nicht klar sichtbar — Schätzungen können ungenauer sein.';

  @override
  String get resultsScaleConfidence => 'Maßstab-Konfidenz';

  @override
  String get resultsScaleConfidenceBody =>
      'Hoch: Besteck klar und unverdeckt sichtbar.\nMittel: Besteck teilweise sichtbar oder schräg.\nNiedrig: Besteck kaum sichtbar — Portionsgrößen können ungenau sein.';

  @override
  String resultsScaleConfidenceLabel(String level) {
    return 'Maßstab-Konfidenz: $level';
  }

  @override
  String get resultsLowConfidenceNudge =>
      'Niedrige Maßstab-Konfidenz — Portionsgrößen können abweichen. Für eine bessere Schätzung das ganze Besteck flach und vollständig im Bild erneut aufnehmen.';

  @override
  String get resultsRetake => 'Erneut aufnehmen';

  @override
  String get resultsNotesLabel => 'Notizen (optional)';

  @override
  String get resultsNotesHint => 'z. B. nach dem Lauf, Schlemmertag';

  @override
  String get resultsSaveMeal => 'Mahlzeit speichern';

  @override
  String get ingredientNameLabel => 'Lebensmittel';

  @override
  String get ingredientEdited => 'bearbeitet';

  @override
  String get ingredientAiValueTooltip =>
      'Kalorienwert von der KI (kein Treffer in den Nährwertdatenbanken)';

  @override
  String get ingredientRemove => 'Zutat entfernen';

  @override
  String ingredientWeight(String unit) {
    return 'Gewicht ($unit)';
  }

  @override
  String ingredientKcalPer100g(String unit) {
    return 'Energie ($unit)';
  }

  @override
  String get ingredientMacros => 'Makros (pro 100g)';

  @override
  String get ingredientProtein => 'Protein (g)';

  @override
  String get ingredientCarbs => 'Kohlenhydrate (g)';

  @override
  String get ingredientFat => 'Fett (g)';

  @override
  String get ingredientIncrease => 'Gewicht um 10g erhöhen';

  @override
  String get ingredientDecrease => 'Gewicht um 10g verringern';

  @override
  String get captureAnalysing => 'Analysiere…';

  @override
  String get captureHint => 'Besteck als Maßstab neben den Teller legen';

  @override
  String get captureScanBarcode => 'Barcode scannen';

  @override
  String get captureTakePhoto => 'Foto aufnehmen';

  @override
  String get capturePickFromGallery => 'Aus Galerie wählen';

  @override
  String get captureGallery => 'Galerie';

  @override
  String get capturePlate => 'Teller';

  @override
  String get captureLoggedToday => 'Heute erfasst';

  @override
  String captureMealLogged(String name) {
    return '$name erfasst';
  }

  @override
  String get captureNoCamera => 'Auf diesem Gerät ist keine Kamera verfügbar.';

  @override
  String captureCameraFailed(String error) {
    return 'Kamera konnte nicht gestartet werden: $error';
  }

  @override
  String get captureTimedOut =>
      'Zeitüberschreitung — Foto für später speichern?';

  @override
  String get captureRateLimit =>
      'Anfragelimit erreicht — Foto für später speichern?';

  @override
  String get captureOverloaded =>
      'Gemini ist gerade nicht verfügbar — Foto für später speichern?';

  @override
  String get captureOffline => 'Keine Verbindung — Foto für später speichern?';

  @override
  String get captureNoContent =>
      'Gemini konnte dieses Foto nicht analysieren — bitte ein anderes versuchen.';

  @override
  String captureApiError(int code) {
    return 'API-Fehler ($code).';
  }

  @override
  String get captureResponseCutOff =>
      'Antwort wurde abgeschnitten — bitte Foto erneut aufnehmen.';

  @override
  String get captureCouldNotRead =>
      'Ergebnisse konnten nicht gelesen werden — bitte Foto erneut aufnehmen.';

  @override
  String get captureUnexpectedError =>
      'Ein unerwarteter Fehler ist aufgetreten.';

  @override
  String get captureSaveForLater => 'Für später speichern';

  @override
  String get capturePhotoSaved =>
      'Foto gespeichert — jederzeit im Verlauf analysierbar.';

  @override
  String get captureApiKeyMissing =>
      'Gemini-API-Schlüssel fehlt oder ist ungültig.';

  @override
  String get captureErrorDetail => 'Fehlerdetails';

  @override
  String get captureCopied => 'In die Zwischenablage kopiert';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsSectionCapture => 'Aufnahme';

  @override
  String get settingsFork => 'Gabel';

  @override
  String get settingsKnife => 'Messer';

  @override
  String get settingsSpoon => 'Löffel';

  @override
  String get settingsDailyGoal => 'Tägliches Kalorienziel';

  @override
  String settingsGoalKcal(String unit) {
    return 'Ziel ($unit)';
  }

  @override
  String get settingsAiModel => 'KI-Modell';

  @override
  String get settingsActive => 'Aktiv';

  @override
  String get settingsApiKeyLabel => 'Gemini-API-Schlüssel';

  @override
  String get settingsSaveKey => 'Schlüssel speichern';

  @override
  String get settingsApiKeyHintPrefix =>
      'Kostenlos — keine Kreditkarte nötig. Melde dich mit einem Google-Konto an unter ';

  @override
  String get settingsGoogleAiStudio => 'Google AI Studio';

  @override
  String get settingsApiKeyHintSuffix =>
      ', dann auf „Get API key“ → „Create API key“ tippen.';

  @override
  String get settingsStorage => 'Speicher';

  @override
  String get settingsCalculating => 'Berechne…';

  @override
  String settingsStorageSummary(String db, String photos) {
    return '$db DB · $photos Fotos';
  }

  @override
  String get settingsExportCsv => 'Als CSV exportieren';

  @override
  String get settingsCreateBackup => 'Backup erstellen';

  @override
  String get settingsRestoreBackup => 'Aus Backup wiederherstellen';

  @override
  String get settingsClearHistory => 'Gesamten Verlauf löschen';

  @override
  String get settingsApiKeyRemoved => 'API-Schlüssel entfernt';

  @override
  String get settingsApiKeySaved => 'API-Schlüssel gespeichert und geprüft ✓';

  @override
  String get settingsApiKeyInvalid =>
      'Ungültiger API-Schlüssel — nicht gespeichert. Bitte prüfen und erneut versuchen.';

  @override
  String get settingsApiKeySavedNoVerify =>
      'Schlüssel gespeichert (konnte nicht geprüft werden — kein Internet)';

  @override
  String settingsBackupFailed(String error) {
    return 'Backup fehlgeschlagen: $error';
  }

  @override
  String get settingsRestoreTitle => 'Backup wiederherstellen?';

  @override
  String get settingsRestoreBody =>
      'Dadurch werden alle aktuellen Daten durch das Backup ersetzt. Die App wird automatisch neu geladen.';

  @override
  String get settingsBackupRestored => 'Backup wiederhergestellt.';

  @override
  String settingsRestoreFailed(String error) {
    return 'Wiederherstellung fehlgeschlagen: $error';
  }

  @override
  String settingsExportFailed(String error) {
    return 'Export fehlgeschlagen: $error';
  }

  @override
  String get settingsClearTitle => 'Gesamten Verlauf löschen?';

  @override
  String get settingsClearBody =>
      'Alle Mahlzeiten und Fotos werden dauerhaft gelöscht.';

  @override
  String get settingsDeleteAll => 'Alle löschen';

  @override
  String get settingsHistoryCleared => 'Verlauf gelöscht.';

  @override
  String get historyTitle => 'Mahlzeiten-Verlauf';

  @override
  String get historyStarred => 'Favoriten';

  @override
  String get historySearchHint => 'Mahlzeiten suchen…';

  @override
  String get historyGoalLine => 'Ziel';

  @override
  String get historyToday => 'Heute';

  @override
  String historyDayTotal(String total, String goal) {
    return '$total / $goal';
  }

  @override
  String get historyDeleteTitle => 'Mahlzeit löschen?';

  @override
  String get historyDeleteBody =>
      'Dadurch werden die Mahlzeit und ihr Foto dauerhaft gelöscht.';

  @override
  String get historyMealDeleted => 'Mahlzeit gelöscht';

  @override
  String get historyPending => 'Ausstehend — noch nicht analysiert';

  @override
  String get historyStar => 'Zu Favoriten';

  @override
  String get historyUnstar => 'Aus Favoriten entfernen';

  @override
  String get historyCopyToToday => 'Auf heute kopieren';

  @override
  String historyCopiedToToday(String name) {
    return '$name auf heute kopiert';
  }

  @override
  String get historyMealFallback => 'Mahlzeit';

  @override
  String get historyEmptyTitle => 'Noch keine Mahlzeiten';

  @override
  String get historyEmptySubtitle =>
      'Mach ein Foto, um deine erste Mahlzeit zu erfassen';

  @override
  String get utensilFork => 'Gabel';

  @override
  String get utensilKnife => 'Messer';

  @override
  String get utensilSpoon => 'Löffel';

  @override
  String get macros => 'Makros';

  @override
  String get macroProtein => 'Protein';

  @override
  String get macroCarbs => 'Kohlenhydrate';

  @override
  String get macroFat => 'Fett';

  @override
  String get macroAbbrevProtein => 'P';

  @override
  String get macroAbbrevCarbs => 'K';

  @override
  String get macroAbbrevFat => 'F';

  @override
  String get mealDetailTitle => 'Mahlzeit-Details';

  @override
  String get mealDetailPendingTitle => 'Ausstehende Mahlzeit';

  @override
  String get mealDetailEditMeal => 'Mahlzeit bearbeiten';

  @override
  String get mealDetailNotFound => 'Mahlzeit nicht gefunden';

  @override
  String get mealDetailApiKeyMissing => 'Gemini-API-Schlüssel fehlt.';

  @override
  String get mealDetailRateLimit =>
      'Anfragelimit erreicht — in einer Minute erneut versuchen.';

  @override
  String get mealDetailOverloaded =>
      'Gemini ist überlastet — gleich erneut versuchen.';

  @override
  String get mealDetailKeyInvalid =>
      'API-Schlüssel ungültig — in den Einstellungen prüfen.';

  @override
  String mealDetailAnalysisFailed(String error) {
    return 'Analyse fehlgeschlagen: $error';
  }

  @override
  String get mealDetailPendingBody =>
      'Dieses Foto wurde gespeichert, aber noch nicht analysiert.';

  @override
  String get mealDetailAnalyzing => 'Analysiere…';

  @override
  String get mealDetailAnalyzeNow => 'Jetzt analysieren';

  @override
  String mealDetailConf(String level) {
    return 'Konf.: $level';
  }

  @override
  String get mealDetailIngredients => 'Zutaten';

  @override
  String get mealDetailIngredientsFromDish => 'Zutaten (aus gekochtem Gericht)';

  @override
  String mealDetailItemSubtitle(String weight, String density) {
    return '$weight · $density';
  }

  @override
  String get mealDetailDishMeal => 'Portion eines gekochten Gerichts';

  @override
  String mealDetailPortion(String weight) {
    return '$weight Portion';
  }

  @override
  String get mealDetailGoToDish => 'Zum Gericht';

  @override
  String get mealDetailEditDish => 'Gericht bearbeiten';

  @override
  String get mealEditTitle => 'Mahlzeit bearbeiten';

  @override
  String get mealEditNewItem => 'Neue Zutat';

  @override
  String get mealEditSaveChanges => 'Änderungen speichern';

  @override
  String get insightsTitle => 'Statistiken';

  @override
  String get insightsCurrentStreak => 'Aktuelle Serie';

  @override
  String get insightsNoStreak => 'Noch keine Serie';

  @override
  String insightsStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get insightsAvgIntake => 'DURCHSCHNITTLICHE TAGESZUFUHR';

  @override
  String get insightsLast7 => 'Letzte 7 Tage';

  @override
  String get insightsLast30 => 'Letzte 30 Tage';

  @override
  String get insightsAvgMacros => 'DURCHSCHNITTLICHE TAGES-MAKROS';

  @override
  String get insightsThisWeek => 'DIESE WOCHE';

  @override
  String get insightsDaysLogged => 'Erfasste Tage';

  @override
  String get insightsOverGoal => 'Über dem Ziel';

  @override
  String insightsOutOf7(int n) {
    return '$n / 7';
  }

  @override
  String get insightsTopMeals => 'AM HÄUFIGSTEN ERFASST';

  @override
  String insightsCount(int count) {
    return '$count×';
  }

  @override
  String insightsApproxKcal(String energy) {
    return '~$energy';
  }

  @override
  String get dishesTitle => 'Gekochte Gerichte';

  @override
  String dishesCardSubtitle(String density, String weight) {
    return '$density · $weight';
  }

  @override
  String get dishesDuplicate => 'Duplizieren';

  @override
  String dishesCopySuffix(String name) {
    return '$name (Kopie)';
  }

  @override
  String get dishesDeleteTitle => 'Gekochtes Gericht löschen?';

  @override
  String dishesDeleteBody(String name) {
    return '„$name“ löschen?';
  }

  @override
  String get dishesEmptyTitle => 'Noch keine gekochten Gerichte';

  @override
  String get dishesEmptySubtitle =>
      'Tippe auf +, um ein gekochtes Gericht zu erfassen';

  @override
  String get dishesNew => 'Neues gekochtes Gericht';

  @override
  String get dishDetailFallbackTitle => 'Gekochtes Gericht';

  @override
  String get dishDetailNotFound => 'Gekochtes Gericht nicht gefunden';

  @override
  String dishYield(String weight) {
    return 'Ertrag: $weight';
  }

  @override
  String get dishLogPortion => 'Portion erfassen';

  @override
  String get logPortionQuestion => 'Wie viel hast du gegessen?';

  @override
  String get logPortionLogMeal => 'Mahlzeit erfassen';

  @override
  String get barcodeScanError =>
      'Barcode konnte nicht gelesen werden — erneut versuchen';

  @override
  String get barcodeScanHint => 'Auf den Barcode der Verpackung richten';

  @override
  String barcodeTitle(String code) {
    return 'Barcode: $code';
  }

  @override
  String get barcodeProductFallback => 'Produkt';

  @override
  String get barcodeProductName => 'Produktname';

  @override
  String barcodePack(String value) {
    return 'Packung: $value';
  }

  @override
  String get barcodeHowMuch => 'Wie viel hattest du?';

  @override
  String barcodeTotal(String energy) {
    return 'Gesamt: $energy';
  }

  @override
  String get barcodeLogMeal => 'Diese Mahlzeit erfassen';

  @override
  String get barcodeAddToDish => 'Zu gekochtem Gericht hinzufügen';

  @override
  String get barcodeAddMoreItems => 'Weitere Zutaten hinzufügen';

  @override
  String barcodeLoggedSnack(String name, String energy) {
    return '$name erfasst ($energy)';
  }

  @override
  String get barcodeNutritionHeader => 'Nährwerte pro 100 g / 100 ml';

  @override
  String barcodeEnergy(String unit) {
    return 'Energie ($unit)';
  }

  @override
  String get barcodeEnterManually => 'Manuell eingeben';

  @override
  String get barcodeNotFoundTitle => 'Produkt nicht gefunden';

  @override
  String get barcodeDbUnreachable => 'Produktdatenbank nicht erreichbar.';

  @override
  String barcodeNoProduct(String code) {
    return 'Kein Produkt für Barcode $code gefunden.';
  }

  @override
  String get barcodeContribute => 'Zu Open Food Facts beitragen';

  @override
  String get barcodeNameRequired => 'Produktname ist erforderlich';

  @override
  String get barcodeProductNameStar => 'Produktname *';

  @override
  String barcodeKcalPer100(String unit) {
    return '$unit pro 100 g';
  }

  @override
  String barcodeZeroKcalWarning(String unit) {
    return 'Mit 0 $unit erfasst — du kannst es später bearbeiten.';
  }

  @override
  String get builderTitle => 'Mahlzeit zusammenstellen';

  @override
  String get builderAddItemFirst => 'Füge zuerst mindestens eine Zutat hinzu';

  @override
  String get builderEmpty =>
      'Noch keine Zutaten — Barcode scannen oder manuell hinzufügen';

  @override
  String get builderAddManually => 'Manuell hinzufügen';

  @override
  String builderItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zutaten',
      one: '1 Zutat',
    );
    return '$_temp0';
  }

  @override
  String builderTotalKcal(String energy) {
    return '$energy gesamt';
  }

  @override
  String get editorNameRequired => 'Name des Gerichts ist erforderlich';

  @override
  String get editorYieldError => 'Ertrag muss größer als 0 sein';

  @override
  String get editorDishName => 'Name des Gerichts *';

  @override
  String editorYieldLabel(String unit) {
    return 'Ertrag ($unit) *';
  }

  @override
  String get editorYieldHint => 'Fertiges Gericht wiegen';

  @override
  String get editorScale => 'Skalieren';

  @override
  String get editorNoIngredients => 'Noch keine Zutaten';

  @override
  String get editorIngredientLabel => 'Zutat';

  @override
  String get editorChooseGallery => 'Aus Galerie wählen';

  @override
  String get editorAddPhoto => 'Foto hinzufügen (optional)';

  @override
  String editorTotalKcal(String energy) {
    return 'Gesamt: $energy';
  }

  @override
  String editorPer100(String basis, String energy) {
    return 'Pro $basis: $energy';
  }

  @override
  String editorPer100Unknown(String basis, String unit) {
    return 'Pro $basis: — $unit';
  }

  @override
  String get editorSearchHint => 'Lebensmitteldatenbank durchsuchen…';

  @override
  String get editorNoResults => 'Keine Ergebnisse gefunden';

  @override
  String get privacyTitle => 'Bevor du startest';

  @override
  String get privacyBody =>
      'Platewise sendet jedes analysierte Foto an die Gemini-API von Google, um Kalorien zu schätzen. Fotos und Mahlzeitendaten werden ansonsten nur auf diesem Gerät gespeichert. Du kannst dies jederzeit in den Einstellungen nachlesen.';

  @override
  String get privacyAccept => 'Verstanden';

  @override
  String get navLog => 'Erfassen';

  @override
  String get navKitchen => 'Küche';

  @override
  String get navInsights => 'Statistiken';

  @override
  String get kitchenTitle => 'Küche';

  @override
  String get kitchenSegmentRecipes => 'Rezepte';

  @override
  String get ingredientEstimatedBadge => 'geschätzt';

  @override
  String get cookThisButton => 'Jetzt kochen';

  @override
  String get cookThisTitle => 'Jetzt kochen';

  @override
  String get cookThisHint =>
      'Passe die Mengen an das an, was du wirklich verwendet hast, und wiege dann das fertige Gericht.';

  @override
  String cookThisExpectedYield(String weight) {
    return 'Letztes Mal ≈ $weight. Bitte wiegen.';
  }

  @override
  String dishCookedFromRecipe(String date) {
    return 'Gekocht am $date nach Rezept';
  }

  @override
  String get barcodeAddTo => 'Hinzufügen zu…';

  @override
  String get addToExistingRecipe => 'Bestehendes Rezept';

  @override
  String get cookbookNew => 'Neues Rezept';

  @override
  String get cookbookEdit => 'Rezept bearbeiten';

  @override
  String get cookbookReviewTitle => 'Importiertes Rezept prüfen';

  @override
  String get cookbookImportLink => 'Aus Link importieren';

  @override
  String get cookbookImportPhoto => 'Aus Foto importieren';

  @override
  String get cookbookImportText => 'Rezepttext einfügen';

  @override
  String get cookbookSearchHint => 'Rezepte oder Zutaten suchen';

  @override
  String get cookbookSort => 'Sortieren';

  @override
  String get cookbookSortRecent => 'Zuletzt geändert';

  @override
  String get cookbookSortName => 'Name';

  @override
  String get cookbookSortKcal => 'Kalorien pro Portion';

  @override
  String cookbookKcalPerServing(String energy) {
    return '$energy / Portion';
  }

  @override
  String cookbookServings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Portionen',
      one: '1 Portion',
    );
    return '$_temp0';
  }

  @override
  String cookbookMinutes(int min) {
    return '$min Min.';
  }

  @override
  String get cookbookDeleteTitle => 'Rezept löschen?';

  @override
  String get cookbookEmptyTitle => 'Noch keine Rezepte';

  @override
  String get cookbookEmptySubtitle =>
      'Erfasse eigene Rezepte oder importiere sie aus einem Link, einem Kochbuchfoto oder kopiertem Text.';

  @override
  String get cookbookAddFirst => 'Rezept hinzufügen';

  @override
  String get cookbookFavorite => 'Favorit';

  @override
  String get cookbookNotFound => 'Rezept nicht gefunden';

  @override
  String cookbookEstimatedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei $count Zutaten sind die Kalorien geschätzt. Prüfe sie unter Bearbeiten.',
      one:
          'Bei 1 Zutat sind die Kalorien geschätzt. Prüfe sie unter Bearbeiten.',
    );
    return '$_temp0';
  }

  @override
  String cookbookReviewEstimated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei $count Zutaten hat die KI die Kalorien geschätzt (markiert). Prüfe sie oder suche in der Datenbank.',
      one:
          'Bei 1 Zutat hat die KI die Kalorien geschätzt (markiert). Prüfe sie oder suche in der Datenbank.',
    );
    return '$_temp0';
  }

  @override
  String get cookbookSteps => 'Zubereitung';

  @override
  String get cookbookServingsLabel => 'Portionen';

  @override
  String get cookbookServingsHint =>
      'Für wie viele Portionen die Mengen unten reichen.';

  @override
  String cookbookPerServing(String macros) {
    return 'Pro Portion: $macros';
  }

  @override
  String cookbookTotal(String energy, String weight) {
    return 'Ganzes Rezept: $energy · $weight roh';
  }

  @override
  String get cookbookOptional => 'optional';

  @override
  String get cookbookNameRequired => 'Rezeptname ist erforderlich';

  @override
  String get cookbookIngredientsRequired => 'Füge mindestens eine Zutat hinzu';

  @override
  String get cookbookNameLabel => 'Rezeptname *';

  @override
  String get cookbookPrepMinutes => 'Vorbereitung';

  @override
  String get cookbookCookMinutes => 'Kochzeit';

  @override
  String get cookbookTagsLabel => 'Stichwörter';

  @override
  String get cookbookTagsHint => 'abendessen, vegetarisch, schnell';

  @override
  String get cookbookDescriptionLabel => 'Beschreibung';

  @override
  String get cookbookSearchInstead => 'Stattdessen in der Datenbank suchen';

  @override
  String get cookbookStepHint => 'Beschreibe diesen Schritt';

  @override
  String get importLinkHint =>
      'Füge den Link einer Rezeptseite ein. Die meisten Rezeptseiten funktionieren ohne KI, andere werden mit Gemini gelesen.';

  @override
  String get importLinkLabel => 'Rezept-Link';

  @override
  String importPhotoHint(int count) {
    return 'Fotografiere oder wähle bis zu $count Bilder eines Rezepts: Kochbuchseiten, Karten oder Screenshots.';
  }

  @override
  String get importTextHint =>
      'Füge ein Rezept aus einer Nachricht, einer Notiz oder einer Website ein.';

  @override
  String get importTextPlaceholder => 'Zutaten und Zubereitung…';

  @override
  String get importButton => 'Importieren';

  @override
  String get importReading => 'Rezept wird gelesen…';

  @override
  String get importReadingHint =>
      'Zutaten werden in Gramm umgerechnet und Kalorien nachgeschlagen. Das kann bis zu einer Minute dauern.';

  @override
  String get importDuplicateTitle => 'Bereits importiert';

  @override
  String get importDuplicateBody =>
      'Ein Rezept von diesem Link ist schon in deinem Kochbuch.';

  @override
  String get importOpenExisting => 'Öffnen';

  @override
  String get importAgain => 'Erneut importieren';

  @override
  String get importPasteInstead => 'Stattdessen Text einfügen';

  @override
  String get importErrorNetwork =>
      'Die Seite konnte nicht geladen werden. Prüfe den Link und deine Verbindung.';

  @override
  String get importErrorNoRecipe => 'Hier wurde kein Rezept gefunden.';

  @override
  String get importErrorNoRecipePhoto =>
      'Kein Rezepttext gefunden. Um eine Mahlzeit zu erfassen, nutze die Kamera im Tab Erfassen.';

  @override
  String get importErrorNoKey =>
      'Dafür ist ein Gemini-API-Schlüssel nötig. Füge ihn in den Einstellungen hinzu.';

  @override
  String get importErrorAi =>
      'Gemini konnte das Rezept nicht lesen. Bitte versuche es erneut.';

  @override
  String get sourceRecipe => 'Rezept';

  @override
  String get logServingButton => 'Portion eintragen';

  @override
  String get logServingQuestion => 'Wie viele Portionen hast du gegessen?';

  @override
  String mealDetailServings(String count) {
    return '$count × Portion';
  }

  @override
  String get mealDetailIngredientsAsLogged => 'Zutaten (wie eingetragen)';

  @override
  String get mealDetailGoToRecipe => 'Zum Rezept';

  @override
  String get mealDetailRecipeDeleted => 'Das Rezept wurde gelöscht.';

  @override
  String mealDetailCookedFromRecipe(String date, String recipe) {
    return 'Gekocht am $date nach $recipe';
  }

  @override
  String get dishSaveAsRecipe => 'Als Rezept speichern';

  @override
  String get dishSaveAsRecipeQuestion =>
      'Wie viele Portionen ergab diese Menge?';

  @override
  String get dishSavedAsRecipe => 'Als Rezept gespeichert';

  @override
  String get cookStart => 'Kochen starten';

  @override
  String get cookModeTooltip => 'Kochmodus';

  @override
  String cookStepOf(int n, int total) {
    return 'Schritt $n von $total';
  }

  @override
  String cookStartTimer(String time) {
    return 'Timer starten · $time';
  }

  @override
  String cookTimerLabel(int n, String time) {
    return 'Schritt $n · $time';
  }

  @override
  String cookTimerDone(int n) {
    return 'Schritt $n · fertig!';
  }

  @override
  String get cookTimerStop => 'Timer stoppen';

  @override
  String cookTimerNotificationTitle(String recipe) {
    return '$recipe: Timer abgelaufen';
  }

  @override
  String cookTimerNotificationBody(int n) {
    return 'Schritt $n ist fertig.';
  }

  @override
  String get cookTimerChannel => 'Koch-Timer';

  @override
  String get cookBack => 'Zurück';

  @override
  String get cookNext => 'Weiter';

  @override
  String get cookDoneWeigh => 'Fertig – Gericht wiegen';

  @override
  String get cookNoSteps =>
      'Dieses Rezept hat keine Schritte. Prüfe die Zutaten und wiege das Gericht, wenn es fertig ist.';

  @override
  String get cookLeaveTitle => 'Kochmodus verlassen?';

  @override
  String get cookLeaveBody => 'Laufende Timer werden gestoppt.';

  @override
  String get cookLeave => 'Verlassen';

  @override
  String get kitchenSegmentFridge => 'Kühlschrank';

  @override
  String get fridgeEmptyTitle => 'Dein Kühlschrank ist leer';

  @override
  String get fridgeEmptyBody =>
      'Füge Produkte hinzu: Foto vom Kühlschrank scannen, Barcodes scannen oder eine Liste tippen. Dann siehst du, was du kochen kannst.';

  @override
  String get fridgeLocationFridge => 'Kühlschrank';

  @override
  String get fridgeLocationFreezer => 'Tiefkühler';

  @override
  String get fridgeLocationPantry => 'Vorrat';

  @override
  String get fridgeSome => 'etwas';

  @override
  String get fridgeExpired => 'abgelaufen';

  @override
  String get fridgeExpiresToday => 'heute';

  @override
  String fridgeExpiresInDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get fridgeWhatCanICook => 'Was kann ich kochen?';

  @override
  String get fridgeScanPhoto => 'Foto scannen';

  @override
  String get fridgeScanBarcodes => 'Barcodes scannen';

  @override
  String get fridgeTypeProducts => 'Produkte eingeben';

  @override
  String fridgeSelected(int n) {
    return '$n ausgewählt';
  }

  @override
  String get fridgeMoveTo => 'Verschieben nach…';

  @override
  String get fridgeFindRecipes => 'Rezepte finden';

  @override
  String fridgeRemoved(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Produkte entfernt',
      one: '1 Produkt entfernt',
    );
    return '$_temp0';
  }

  @override
  String get fridgeItemName => 'Produkt';

  @override
  String fridgeItemGrams(String unit) {
    return 'Menge in $unit (optional)';
  }

  @override
  String get fridgeItemExpires => 'Mindestens haltbar bis';

  @override
  String get fridgeItemNoDate => 'Kein Datum';

  @override
  String get fridgeEditItem => 'Produkt bearbeiten';

  @override
  String get fridgeAddTitle => 'Produkte hinzufügen';

  @override
  String get fridgeQuickListLabel => 'Produkte';

  @override
  String get fridgeQuickListHint => 'Eier, 2 Tomaten, 500g Hackfleisch, Feta';

  @override
  String get fridgeQuickListHelp =>
      'Produkte mit Komma oder Zeilenumbruch trennen. Mengen in g, kg, ml, oz oder lb werden übernommen.';

  @override
  String fridgeAddCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Produkte hinzufügen',
      one: '1 Produkt hinzufügen',
      zero: 'Hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String get fridgeSearchDatabase => 'In der Lebensmitteldatenbank suchen';

  @override
  String fridgeAdded(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Produkte hinzugefügt',
      one: '1 Produkt hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get fridgeAddTo => 'Hinzufügen zu';

  @override
  String fridgeScanAdded(String name) {
    return 'Hinzugefügt: $name';
  }

  @override
  String fridgeScanUnknown(String code) {
    return 'Unbekanntes Produkt $code';
  }

  @override
  String get fridgeScanUnknownAdded =>
      'Unbekanntes Produkt hinzugefügt. Benenne es in der Liste um.';

  @override
  String fridgeScanCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n Produkte hinzugefügt',
      one: '1 Produkt hinzugefügt',
      zero: 'Produkte nacheinander scannen',
    );
    return '$_temp0';
  }

  @override
  String get fridgeScanDone => 'Fertig';

  @override
  String get fridgeScanPhotoTitle => 'Kühlschrank scannen';

  @override
  String get fridgeScanPhotoHint =>
      'Mach bis zu 4 Fotos vom offenen Kühlschrank, einem Regal oder Einkäufen auf dem Tisch.';

  @override
  String get fridgeScanPhotoButton => 'Produkte erkennen';

  @override
  String get fridgeScanPhotoWorking => 'Suche nach Lebensmitteln…';

  @override
  String get fridgeScanNothing =>
      'Keine Lebensmittel erkannt. Versuch ein näheres, gut beleuchtetes Foto.';

  @override
  String get fridgeScanReviewTitle => 'Gefundenes prüfen';

  @override
  String get fridgeAlreadyInFridge => 'schon zu Hause';

  @override
  String get fridgeNeedsApiKey =>
      'Foto-Scan und neue Rezeptideen brauchen einen Gemini-API-Schlüssel (Einstellungen). Alles andere funktioniert offline.';

  @override
  String get cookFindIngredientsHint =>
      'Tippen zum Weglassen, lange drücken = muss verwendet werden.';

  @override
  String get cookFindFilters => 'Filter';

  @override
  String cookFindMaxKcal(String unit) {
    return 'Max. $unit pro Portion';
  }

  @override
  String cookFindFitsToday(String energy) {
    return 'Passt heute (≤ $energy)';
  }

  @override
  String get cookFindAny => 'Egal';

  @override
  String get cookFindMaxTime => 'Max. Zeit';

  @override
  String get cookFindMealType => 'Mahlzeit';

  @override
  String get cookFindFromCookbook => 'Aus deinem Kochbuch';

  @override
  String cookFindHaveOf(int have, int total) {
    return 'Du hast $have von $total';
  }

  @override
  String cookFindLow(String name) {
    return '$name (knapp)';
  }

  @override
  String get cookFindMissing => 'Fehlt';

  @override
  String get cookFindNoMatches =>
      'Noch passt kein Rezept aus deinem Kochbuch gut.';

  @override
  String get cookFindEmptyCookbook =>
      'Speichere oder importiere Rezepte, um hier Treffer zu sehen.';

  @override
  String get cookFindNewIdeas => 'Neue Ideen holen';

  @override
  String get cookFindNewIdeasHint =>
      'Fragt Gemini nach 3–5 Rezepten mit deiner Auswahl.';

  @override
  String get cookFindIdeas => 'Neue Ideen';

  @override
  String get cookFindSave => 'Ins Kochbuch';

  @override
  String get cookFindCookNow => 'Jetzt kochen';

  @override
  String get cookFindNothingSelected => 'Wähle mindestens ein Produkt.';

  @override
  String get cookFindNoIdeas =>
      'Keine Ideen erhalten. Versuch es mit mehr Produkten.';

  @override
  String get dietVegetarian => 'Vegetarisch';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietNoPork => 'Ohne Schwein';

  @override
  String get dietGlutenFree => 'Glutenfrei';

  @override
  String get settingsSectionKitchen => 'Küche';

  @override
  String get settingsStaples => 'Immer im Haus';

  @override
  String get settingsStaplesHint =>
      'Diese müssen nicht in der Kühlschrankliste stehen; Rezepte damit gelten trotzdem als kochbar.';

  @override
  String get settingsAddStaple => 'Grundzutat hinzufügen';

  @override
  String get settingsDiet => 'Ernährung für neue Rezeptideen';

  @override
  String get settingsAutoDeduct => 'Kühlschrank nach dem Kochen aktualisieren';

  @override
  String get deductTitle => 'Kühlschrank aktualisieren?';

  @override
  String get deductBody => 'Diese Produkte stecken im Gericht.';

  @override
  String get deductUsedUp => 'Aufgebraucht';

  @override
  String get deductStillSome => 'Noch etwas da';

  @override
  String get deductLeft => 'Übrig';

  @override
  String get deductDontAsk => 'Nicht mehr fragen';

  @override
  String get deductSkip => 'Überspringen';

  @override
  String get deductUpdate => 'Aktualisieren';

  @override
  String get settingsSectionUnits => 'Einheiten';

  @override
  String get settingsUnitWeight => 'Gewicht';

  @override
  String get settingsUnitEnergy => 'Energie';

  @override
  String get settingsUnitLength => 'Besteck-Länge';

  @override
  String settingsUnitPreview(String example) {
    return 'Beispiel: $example';
  }

  @override
  String get settingsKitchenMeasures => 'Küchenmaße';

  @override
  String get settingsKitchenMeasuresHint =>
      'Stück, Löffel und Tassen für Rezepte und den Kühlschrank';

  @override
  String get measurePcs => 'Stk.';

  @override
  String get measureTsp => 'TL';

  @override
  String get measureTbsp => 'EL';

  @override
  String get measureCup => 'Tasse';

  @override
  String get measureMl => 'ml';

  @override
  String get measurePinch => 'Prise';

  @override
  String get measureAmount => 'Menge';

  @override
  String get measureUnit => 'Einheit';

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
    return 'Wie viel wiegt 1 $unit?';
  }

  @override
  String measureMissingOnSave(String names) {
    return 'Gewicht pro Einheit fehlt bei: $names';
  }

  @override
  String get helpTitle => 'Hilfe';

  @override
  String get helpTooltip => 'Hilfe zu diesem Bildschirm';

  @override
  String get helpOpenInBrowser => 'Im Browser öffnen';

  @override
  String get helpLoadError => 'Die Hilfeseiten konnten nicht geöffnet werden.';

  @override
  String get settingsHelp => 'Hilfe';

  @override
  String get settingsHelpHint =>
      'So funktionieren die Bildschirme, Datenschutz und FAQ';

  @override
  String get settingsVersionCopied => 'Version kopiert';

  @override
  String get settingsDataSources => 'Datenquellen';

  @override
  String get settingsDataSourcesHint =>
      'Lebensmitteldatenbanken, Quellenangaben und Lizenzen';

  @override
  String get sourcesIntro =>
      'Die Kalorienwerte stammen aus diesen Datenbanken. Alle außer Open Food Facts sind in die App eingebaut und funktionieren offline; Open Food Facts wird beim Scannen eines Barcodes online abgefragt.';

  @override
  String get sourcesBlsUse =>
      'Gerichte und deutsche Lebensmittel bei Foto-Schätzungen und Rezeptimporten sowie die Zutatensuche.';

  @override
  String get sourcesUsdaUse =>
      'Einzelne Lebensmittel bei Foto-Schätzungen und Rezeptimporten.';

  @override
  String get sourcesSfcdUse => 'Die Zutatensuche.';

  @override
  String get sourcesOffUse => 'Produkte, die per Barcode gefunden werden.';

  @override
  String get sourcesAdapted =>
      'Für die App angepasst: nur Energie und Makronährstoffe sind enthalten.';

  @override
  String get sourcesWebsite => 'Website';
}
