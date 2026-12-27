import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:platewise/core/database/products_repository.dart';
import 'package:platewise/core/services/providers.dart';
import 'package:platewise/core/units/unit_scope.dart';
import 'package:platewise/core/units/units.dart';
import 'package:platewise/features/barcode/barcode_result_screen.dart';
import 'package:platewise/l10n/app_localizations.dart';
import 'package:platewise/models/cached_product.dart';

class _Products extends ProductsRepository {
  @override
  Future<CachedProduct?> getByBarcode(String barcode) async => CachedProduct(
    barcode: barcode,
    name: 'Naturjoghurt',
    brand: 'Grüntal',
    packSizeG: 250,
    kcalPer100g: 64,
    source: 'off',
    fetchedAt: 0,
  );
}

void main() {
  for (final pickMode in [false, true]) {
    testWidgets('German action buttons get the full width at phone size'
        '${pickMode ? ' (pick mode)' : ''}', (t) async {
      // A small phone: 360 × 740 logical pixels.
      t.view.physicalSize = const Size(1080, 2220);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            productsRepositoryProvider.overrideWithValue(_Products()),
          ],
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: UnitScope(
              prefs: const UnitPrefs(),
              child: BarcodeResultScreen(
                barcode: '4000000000000',
                pickMode: pickMode,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      // Each action button gets the whole content width, so long German
      // labels have room. (The test font draws every glyph as a square, so
      // line counts here would not match a real phone; widths do.)
      final content = t.view.physicalSize.width / t.view.devicePixelRatio - 32;
      for (final label in [
        'Diese Mahlzeit erfassen',
        pickMode ? 'Zu gekochtem Gericht hinzufügen' : 'Hinzufügen zu…',
      ]) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        await t.scrollUntilVisible(
          button,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(t.getSize(button).width, closeTo(content, 1), reason: label);
      }
      expect(t.takeException(), isNull);
    });
  }
}
