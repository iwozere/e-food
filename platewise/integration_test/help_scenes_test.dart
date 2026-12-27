// The recorded help clips (CR-10-B). Run through the host script, which
// records each scene on an emulator and converts it to animated WebP:
//
//   python tool/help_capture/capture.py
//
// Each scene uses invented demo data and canned AI answers; nothing leaves
// the device.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'package:platewise/core/database/app_database.dart';

import '../tool/help_capture/demo_data.dart';
import 'help_scenes/harness.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  setUpAll(() async {
    await initializeDateFormatting();
    // ignore: avoid_print
    print('HELP_SCENES_READY');
  });

  tearDownAll(AppDatabase.closeAll);

  scene('capture', (_) => '/', (s) async {
    await s.tap(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == s.l.captureTakePhoto,
      ),
    );
    await s.waitFor(find.text(s.l.resultsSaveMeal));
    await s.pause(1200);
    final plus = find.byTooltip(s.l.ingredientIncrease);
    await s.tap(plus, after: 400);
    await s.tap(plus, after: 400);
    await s.tap(plus);
    await s.tap(find.text(s.l.resultsSaveMeal));
  });

  scene('barcode', (_) => '/', (s) async {
    await s.tap(find.byTooltip(s.l.captureScanBarcode));
    await s.pause(1200);
    s.barcodes.add(demoBarcode);
    await s.waitFor(find.text(s.l.barcodeLogMeal));
    await s.pause(1000);
    await s.type(
      find.descendant(
        of: find.ancestor(
          of: find.text(s.l.barcodeHowMuch),
          matching: find.byType(Card),
        ),
        matching: find.byType(TextField),
      ),
      '250',
    );
    await s.reveal(find.text(s.l.barcodeLogMeal));
    await s.tap(find.text(s.l.barcodeLogMeal));
  });

  scene('import', (_) => '/kitchen', (s) async {
    await s.tap(find.byType(FloatingActionButton));
    await s.tap(find.text(s.l.cookbookImportLink));
    await s.type(
      find.byType(TextField),
      'https://example.com/lemon-chickpea-salad',
    );
    await s.tap(find.text(s.l.importButton));
    await s.waitFor(find.text(s.l.cookbookReviewTitle));
    await s.pause(1500);
    await s.scroll(find.byType(Scrollable), 500);
    await s.pause(800);
    await s.tap(find.text(s.l.actionSave));
  });

  scene('cookmode', (ids) => '/cookbook/${ids.recipeId}', (s) async {
    await s.tap(find.text(s.l.cookStart));
    await s.tap(find.textContaining(s.l.cookStartTimer('').trim()));
    await s.pause(2500);
    await s.tap(find.text(s.l.cookNext));
    await s.pause(1200);
    await s.tap(find.text(s.l.cookNext));
  });

  scene('dish', (ids) => '/dishes/${ids.dishId}', (s) async {
    await s.tap(find.text(s.l.dishLogPortion));
    await s.type(find.byType(TextField).first, '350');
    await s.tap(find.text(s.l.logPortionLogMeal));
  });

  scene('fridge-scan', (_) => '/kitchen?tab=fridge', (s) async {
    await s.tap(find.byType(FloatingActionButton));
    await s.tap(find.text(s.l.fridgeScanPhoto));
    await s.tap(find.text(s.l.captureTakePhoto));
    await s.tap(find.text(s.l.fridgeScanPhotoButton));
    await s.waitFor(find.text(s.l.fridgeScanReviewTitle));
    await s.pause(1500);
    await s.tap(
      find.ancestor(
        of: find.byIcon(Icons.add),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    );
  });

  scene('fridge-cook', (_) => '/kitchen?tab=fridge', (s) async {
    await s.tap(find.text(s.l.fridgeWhatCanICook));
    await s.tap(find.text(s.d.t('Pasta', 'Nudeln')));
    await s.longPress(find.text(s.d.t('Eggs', 'Eier')));
    await s.pause(800);
    await s.tap(find.text('Shakshuka'));
  });

  scene('history', (_) => '/history', (s) async {
    await s.tap(find.byTooltip(s.l.historyStar));
    await s.longPress(
      find.text(s.d.t('Oatmeal with berries', 'Haferbrei mit Beeren')),
    );
    await s.tap(find.text(s.l.historyCopyToToday));
  });
}
