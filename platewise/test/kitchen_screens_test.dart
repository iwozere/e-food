import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/features/cookbook/cookbook_editor_screen.dart';
import 'package:platewise/features/cookbook/recipe_import_screen.dart';
import 'package:platewise/features/dishes/dish_editor_screen.dart';
import 'package:platewise/main.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cookbook_step.dart';

// Renders the CR-06 screens through the real router, so layout errors and
// broken routes fail here rather than on a device.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'privacy_ack': true});
    await AppDatabase.openTestDb();
  });

  tearDown(AppDatabase.closeAll);

  /// Starts the app on [location]. Database calls are real I/O, so let them
  /// finish outside the fake clock before drawing the result.
  ///
  /// The default is a 392 dp wide phone. The test font's glyphs are much wider
  /// than real ones, so a smaller [devicePixelRatio] (a wider screen) is used
  /// where an older screen only overflows because of that font.
  Future<GoRouterHelper> start(WidgetTester t, String location,
      {double devicePixelRatio = 2.75}) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = devicePixelRatio;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [initialLocationProvider.overrideWithValue(location)],
      child: const PlatewiseApp(),
    ));
    final helper = GoRouterHelper(t);
    await helper.settle();
    return helper;
  }

  testWidgets('Kitchen switches between recipes and cooked dishes', (t) async {
    final app = await start(t, '/kitchen');
    expect(find.text('Kitchen'), findsWidgets);
    expect(find.text('No recipes yet'), findsOneWidget);

    await t.tap(find.text('Cooked dishes'));
    await app.settle();
    expect(find.text('No cooked dishes yet'), findsOneWidget);

    await t.tap(find.text('Recipes').first);
    await app.settle();
    await t.tap(find.byType(FloatingActionButton));
    await app.settle();
    expect(find.text('Import from link'), findsOneWidget);
    expect(find.text('Import from photo'), findsOneWidget);
    expect(find.text('Paste recipe text'), findsOneWidget);
  });

  testWidgets('recipe detail scales servings and starts Cook this', (t) async {
    late int id;
    await t.runAsync(() async {
      id = await CookbookRepository().insertRecipe(CookbookRecipe(
        name: 'Lentil soup',
        servings: 2,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        tags: const ['dinner'],
        ingredients: const [
          CookbookIngredient(name: 'Lentils', grams: 200, kcalPer100g: 350),
          CookbookIngredient(
              name: 'Carrot', grams: 100, kcalPer100g: 41, source: 'ai_estimate'),
        ],
        steps: const [CookbookStep(text: 'Simmer 20 minutes')],
      ));
    });
    final app = await start(t, '/cookbook/$id');

    expect(find.text('Lentil soup'), findsWidgets);
    expect(find.text('371 kcal / serving'), findsOneWidget); // 741 / 2 = 370.5
    expect(find.text('200 g'), findsOneWidget);
    expect(find.text('Simmer 20 minutes'), findsOneWidget);

    await t.tap(find.byIcon(Icons.add));
    await app.settle();
    // 2 → 3 servings: 200 g lentils become 300 g; per serving stays the same.
    expect(find.text('300 g'), findsOneWidget);
    expect(find.text('371 kcal / serving'), findsOneWidget);
  });

  testWidgets('recipe editor and import screens build', (t) async {
    final app = await start(t, '/cookbook/new');
    expect(find.byType(CookbookEditorScreen), findsOneWidget);
    expect(find.text('New recipe'), findsOneWidget);

    for (final mode in ImportMode.values) {
      final router =
          ProviderScope.containerOf(t.element(find.byType(PlatewiseApp)))
              .read(routerProvider);
      router.go('/cookbook/import', extra: mode);
      await app.settle();
      expect(find.byType(RecipeImportScreen), findsOneWidget);
    }
  });

  testWidgets('Cook this opens the dish editor prefilled', (t) async {
    late int id;
    await t.runAsync(() async {
      id = await CookbookRepository().insertRecipe(CookbookRecipe(
        name: 'Chili',
        servings: 4,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        ingredients: const [
          CookbookIngredient(name: 'Beans', grams: 500, kcalPer100g: 120),
          CookbookIngredient(name: 'Salt', grams: 0, kcalPer100g: 0),
        ],
      ));
    });
    final app = await start(t, '/cookbook/$id');
    await t.scrollUntilVisible(find.text('Cook this'), 200);
    await t.tap(find.text('Cook this'));
    await app.settle();

    final editor = find.byType(DishEditorScreen);
    expect(editor, findsOneWidget);
    final widget = t.widget<DishEditorScreen>(editor);
    expect(widget.fromRecipe!.id, id);
    expect(find.widgetWithText(TextField, 'Chili'), findsOneWidget);
    expect(find.text('Beans'), findsOneWidget);
    expect(find.text('Salt'), findsNothing, reason: 'weightless rows dropped');
  });
}

/// Pumps frames while letting real async work (sqflite) complete.
class GoRouterHelper {
  final WidgetTester t;
  GoRouterHelper(this.t);

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 400));
    }
  }
}
