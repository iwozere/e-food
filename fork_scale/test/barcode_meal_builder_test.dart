import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fork_scale/core/theme/app_theme.dart';
import 'package:fork_scale/features/barcode/barcode_meal_builder_screen.dart';
import 'package:fork_scale/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

// Uses the real theme: its full-width buttons once broke this screen's layout.
void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('log button is laid out ($locale)', (t) async {
      await t.pumpWidget(ProviderScope(
        child: MaterialApp(
          theme: appTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const BarcodeMealBuilderScreen(),
        ),
      ));
      await t.pump();

      expect(t.takeException(), isNull);
      final button = find.ancestor(
          of: find.byIcon(Icons.check), matching: find.byType(FilledButton));
      expect(button.hitTestable(), findsOneWidget);
      final rect = t.getRect(button);
      expect(rect.left, greaterThan(0));
      expect(rect.right, lessThanOrEqualTo(800));
    });
  }
}
