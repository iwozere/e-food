import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fork_scale/features/history/meal_edit_screen.dart';
import 'package:fork_scale/features/results/results_screen.dart';
import 'package:fork_scale/l10n/app_localizations.dart';
import 'package:fork_scale/models/analysis_result.dart';
import 'package:fork_scale/models/enums.dart';
import 'package:fork_scale/models/meal.dart';
import 'package:fork_scale/models/meal_item.dart';

// Typing into an ingredient must never rebuild the field from scratch: that
// closed the keyboard after every character.
void main() {
  const rice =
      MealItem(name: 'Rice', weightG: 100, kcalPer100g: 130, totalKcal: 130);
  const egg =
      MealItem(name: 'Egg', weightG: 50, kcalPer100g: 155, totalKcal: 77.5);

  Widget app(Widget home) => ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      );

  final screens = <String, Widget>{
    'results screen': const ResultsScreen(
      result: AnalysisResult(
          utensilDetected: true,
          items: [rice, egg],
          totalKcal: 207.5,
          photoPath: '',
          utensil: 'fork'),
    ),
    'edit screen': MealEditScreen(
      meal: Meal(
          id: 1,
          createdAt: DateTime(2026),
          photoPath: '',
          totalKcal: 207.5,
          utensil: Utensil.fork,
          modelUsed: 'test',
          items: const [rice, egg]),
    ),
  };

  EditableText field(WidgetTester t, int i) =>
      t.widget<EditableText>(find.byType(EditableText).at(i));

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name keeps focus and text while typing', (t) async {
      await t.pumpWidget(app(screen));
      await t.pumpAndSettle();

      await t.tap(find.byType(EditableText).at(0));
      await t.pump();
      for (final text in ['Rice ', 'Rice p', 'Rice pilaf']) {
        t.testTextInput.enterText(text);
        await t.pump();
        expect(field(t, 0).focusNode.hasFocus, isTrue);
        expect(field(t, 0).controller.text, text);
        expect(field(t, 0).controller.selection.baseOffset, text.length);
      }
      expect(t.testTextInput.isVisible, isTrue);
    });

    testWidgets('$name does not round a decimal weight mid-typing', (t) async {
      await t.pumpWidget(app(screen));
      await t.pumpAndSettle();
      expect(field(t, 1).controller.text, '100'); // the weight field
      await t.tap(find.byType(EditableText).at(1));
      await t.pump();
      for (final text in ['12', '12.', '12.5']) {
        t.testTextInput.enterText(text);
        await t.pump();
        expect(field(t, 1).controller.text, text);
        expect(field(t, 1).focusNode.hasFocus, isTrue);
      }
    });

    testWidgets('$name shows the right item after a delete', (t) async {
      await t.pumpWidget(app(screen));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.delete_outline).first);
      await t.pumpAndSettle();
      expect(field(t, 0).controller.text, 'Egg');
    });
  }
}
