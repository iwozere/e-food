import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/database/cooked_dishes_repository.dart';
import 'package:platewise/core/database/meals_repository.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/cook_mode_platform.dart';
import 'package:platewise/features/cookbook/cookbook_detail_screen.dart';
import 'package:platewise/features/cookbook/cookbook_editor_screen.dart';
import 'package:platewise/features/cookbook/log_serving_sheet.dart';
import 'package:platewise/features/cookbook/recipe_import_screen.dart';
import 'package:platewise/features/cookmode/cook_mode_screen.dart';
import 'package:platewise/features/dishes/dish_editor_screen.dart';
import 'package:platewise/main.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cookbook_step.dart';
import 'package:platewise/models/cooked_dish.dart';
import 'package:platewise/models/dish_item.dart';
import 'package:platewise/models/enums.dart';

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
  Future<GoRouterHelper> start(
    WidgetTester t,
    String location, {
    double devicePixelRatio = 2.75,
    List<Override> overrides = const [],
  }) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = devicePixelRatio;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue(location),
          ...overrides,
        ],
        child: const PlatewiseApp(),
      ),
    );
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
      id = await CookbookRepository().insertRecipe(
        CookbookRecipe(
          name: 'Lentil soup',
          servings: 2,
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
          tags: const ['dinner'],
          ingredients: const [
            CookbookIngredient(name: 'Lentils', grams: 200, kcalPer100g: 350),
            CookbookIngredient(
              name: 'Carrot',
              grams: 100,
              kcalPer100g: 41,
              source: 'ai_estimate',
            ),
          ],
          steps: const [CookbookStep(text: 'Simmer 20 minutes')],
        ),
      );
    });
    final app = await start(t, '/cookbook/$id');

    expect(find.text('Lentil soup'), findsWidgets);
    expect(find.text('371 kcal / serving'), findsOneWidget); // 741 / 2 = 370.5
    expect(find.text('200 g'), findsOneWidget);

    await t.tap(find.byIcon(Icons.add));
    await app.settle();
    // 2 → 3 servings: 200 g lentils become 300 g; per serving stays the same.
    expect(find.text('300 g'), findsOneWidget);
    expect(find.text('371 kcal / serving'), findsOneWidget);

    await t.scrollUntilVisible(find.text('Simmer 20 minutes'), 200);
    expect(find.text('Simmer 20 minutes'), findsOneWidget);
  });

  testWidgets('recipe editor and import screens build', (t) async {
    final app = await start(t, '/cookbook/new');
    expect(find.byType(CookbookEditorScreen), findsOneWidget);
    expect(find.text('New recipe'), findsOneWidget);

    for (final mode in ImportMode.values) {
      final router = ProviderScope.containerOf(
        t.element(find.byType(PlatewiseApp)),
      ).read(routerProvider);
      router.go('/cookbook/import', extra: mode);
      await app.settle();
      expect(find.byType(RecipeImportScreen), findsOneWidget);
    }
  });

  testWidgets('Cook this opens the dish editor prefilled', (t) async {
    late int id;
    await t.runAsync(() async {
      id = await CookbookRepository().insertRecipe(
        CookbookRecipe(
          name: 'Chili',
          servings: 4,
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
          ingredients: const [
            CookbookIngredient(name: 'Beans', grams: 500, kcalPer100g: 120),
            CookbookIngredient(name: 'Salt', grams: 0, kcalPer100g: 0),
          ],
        ),
      );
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

  CookbookRecipe porridge() => CookbookRecipe(
    name: 'Porridge',
    servings: 2,
    createdAt: DateTime(2026, 12, 1),
    updatedAt: DateTime(2026, 12, 1),
    ingredients: const [
      CookbookIngredient(name: 'Oats', grams: 100, kcalPer100g: 380),
      CookbookIngredient(name: 'Milk', grams: 400, kcalPer100g: 64),
    ],
  );

  testWidgets('Log a serving saves the chosen servings', (t) async {
    late int id;
    await t.runAsync(() async {
      id = await CookbookRepository().insertRecipe(porridge());
    });
    final app = await start(t, '/cookbook/$id');
    await t.scrollUntilVisible(find.text('Log a serving'), 200);
    await t.tap(find.text('Log a serving'));
    await app.settle();

    expect(find.byType(LogServingSheet), findsOneWidget);
    expect(find.text('318 kcal'), findsOneWidget); // 636 / 2
    await t.tap(
      find.descendant(
        of: find.byType(LogServingSheet),
        matching: find.byIcon(Icons.add_circle_outline),
      ),
    );
    await t.pump();
    expect(find.byKey(const ValueKey('servingsValue')), findsOneWidget);
    expect(find.text('1.5'), findsOneWidget);
    expect(find.text('477 kcal'), findsOneWidget);

    // Logging ends on History, whose row shows where the meal came from.
    await t.tap(find.text('Log meal'));
    await app.settle();
    expect(find.textContaining('📖 Recipe'), findsOneWidget);

    final meals = await t.runAsync(
      () => AppDatabase.mealsDb.then(
        (db) => db.query('meals', columns: ['id', 'source']),
      ),
    );
    expect(meals, hasLength(1));
    expect(meals!.single['source'], 'recipe_serving');
  });

  testWidgets('a logged serving shows its ingredients and the recipe link', (
    t,
  ) async {
    late int mealId;
    await t.runAsync(() async {
      final repo = CookbookRepository();
      final recipe = (await repo.getRecipe(
        await repo.insertRecipe(porridge()),
      ))!;
      mealId = await MealsRepository().insertMeal(
        mealFromRecipeServing(
          recipe,
          servings: 1,
          at: DateTime(2026, 12, 27, 8),
        ),
      );
    });
    final app = await start(t, '/history/$mealId');
    expect(find.text('Porridge'), findsWidgets);
    expect(find.text('1 × serving'), findsOneWidget);
    expect(find.text('Ingredients (as logged)'), findsOneWidget);
    expect(find.text('Oats'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);

    await t.scrollUntilVisible(find.text('Go to recipe'), 200);
    await t.tap(find.text('Go to recipe'));
    await app.settle();
    expect(find.byType(CookbookDetailScreen), findsOneWidget);
  });

  testWidgets('Save as recipe turns a cooked dish into a linked recipe', (
    t,
  ) async {
    late int dishId;
    await t.runAsync(() async {
      dishId = await CookedDishesRepository().insertDish(
        CookedDish(
          name: 'Stew',
          yieldG: 900,
          kcalPer100g: 100,
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
          items: const [
            DishItem(
              name: 'Beef',
              weightG: 600,
              kcalPer100g: 150,
              totalKcal: 900,
            ),
          ],
        ),
      );
    });
    final app = await start(t, '/dishes/$dishId');
    await t.tap(find.byType(PopupMenuButton<void>));
    await app.settle();
    await t.tap(find.text('Save as recipe'));
    await app.settle();
    expect(find.text('How many servings did this batch make?'), findsOneWidget);
    await t.tap(find.byIcon(Icons.remove)); // 4 → 3
    await t.pump();
    await t.tap(find.text('Save'));
    await app.settle();

    expect(find.byType(CookbookDetailScreen), findsOneWidget);
    expect(find.text('300 kcal / serving'), findsOneWidget);
    final dish = await t.runAsync(
      () => CookedDishesRepository().getDish(dishId),
    );
    expect(dish!.templateId, isNotNull);
    final recipe = await t.runAsync(
      () => CookbookRepository().getRecipe(dish.templateId!),
    );
    expect(recipe!.servings, 3);
    expect(recipe.sourceKind, RecipeSourceKind.dish);
    expect(MealSource.values, contains(MealSource.recipeServing));
  });

  testWidgets('cook mode walks the steps, runs a timer and ends at weighing', (
    t,
  ) async {
    late int id;
    await t.runAsync(() async {
      id = await CookbookRepository().insertRecipe(
        CookbookRecipe(
          name: 'Rice',
          servings: 2,
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
          ingredients: const [
            CookbookIngredient(name: 'Rice', grams: 150, kcalPer100g: 360),
          ],
          steps: const [
            CookbookStep(text: 'Rinse the rice.'),
            CookbookStep(text: 'Simmer for 2 minutes.'),
          ],
        ),
      );
    });
    final platform = _FakeCookModePlatform();
    var clock = DateTime(2026, 12, 27, 18);
    final app = await start(
      t,
      '/cookbook/$id',
      overrides: [
        cookModePlatformProvider.overrideWithValue(platform),
        cookModeClockProvider.overrideWithValue(() => clock),
      ],
    );

    await t.scrollUntilVisible(find.text('Start cooking'), 200);
    await t.tap(find.text('Start cooking'));
    await app.settle();
    expect(find.byType(CookModeScreen), findsOneWidget);
    expect(platform.screenOn, isTrue);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Rinse the rice.'), findsOneWidget);
    expect(find.textContaining('Start timer'), findsNothing);

    await t.tap(find.byIcon(Icons.checklist));
    await app.settle();
    expect(find.text('150 g'), findsOneWidget);
    await t.tap(find.byType(CheckboxListTile));
    await t.pump();
    expect(
      t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    Navigator.of(t.element(find.byType(CheckboxListTile))).pop();
    await app.settle();

    await t.tap(find.text('Next'));
    await app.settle();
    expect(find.text('Step 2 of 2'), findsOneWidget);
    await t.tap(find.text('Start timer · 2:00'));
    await t.pump();
    expect(platform.scheduled, [const Duration(minutes: 2)]);
    expect(find.text('Step 2 · 2:00'), findsOneWidget);

    clock = clock.add(const Duration(seconds: 61));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Step 2 · 0:59'), findsOneWidget);

    clock = clock.add(const Duration(seconds: 60));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Step 2 · done!'), findsOneWidget);
    expect(platform.shownNow, 1);

    await t.tap(find.text('Done — weigh the dish'));
    await app.settle();
    expect(find.byType(DishEditorScreen), findsOneWidget);
    expect(
      t
          .widget<DishEditorScreen>(find.byType(DishEditorScreen))
          .fromRecipe!
          .name,
      'Rice',
    );
    expect(platform.screenOn, isFalse);
    expect(platform.cancelled, isNotEmpty);
  });

  testWidgets('leaving cook mode with a running timer asks first', (t) async {
    final platform = _FakeCookModePlatform();
    late int id;
    await t.runAsync(() async {
      id = await CookbookRepository().insertRecipe(
        CookbookRecipe(
          name: 'Eggs',
          servings: 1,
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
          steps: const [CookbookStep(text: 'Boil', timerSeconds: 420)],
        ),
      );
    });
    final app = await start(
      t,
      '/cookbook/$id/cook',
      overrides: [
        cookModePlatformProvider.overrideWithValue(platform),
        cookModeClockProvider.overrideWithValue(() => DateTime(2026, 12, 27)),
      ],
    );
    await t.tap(find.text('Start timer · 7:00'));
    await t.pump();
    // The app bar's close button, not the timer chip's stop icon.
    await t.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.close),
      ),
    );
    await app.settle();
    expect(find.text('Leave cook mode?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await app.settle();
    expect(find.byType(CookModeScreen), findsOneWidget);
    expect(platform.cancelled, isEmpty);

    await t.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.close),
      ),
    );
    await app.settle();
    await t.tap(find.text('Leave'));
    await app.settle();
    expect(find.byType(CookModeScreen), findsNothing);
    expect(platform.cancelled, hasLength(1));
    expect(platform.screenOn, isFalse);
  });
}

class _FakeCookModePlatform implements CookModePlatform {
  bool screenOn = false;
  final scheduled = <Duration>[];
  final cancelled = <int>[];
  int shownNow = 0;

  @override
  Future<void> keepScreenOn(bool on) async => screenOn = on;

  @override
  Future<void> scheduleAlert(
    int id,
    Duration after, {
    required String title,
    required String body,
    required String channel,
  }) async => scheduled.add(after);

  @override
  Future<void> alertNow(
    int id, {
    required String title,
    required String body,
    required String channel,
  }) async => shownNow++;

  @override
  Future<void> cancelAlert(int id) async => cancelled.add(id);
}

/// Pumps frames while letting real async work (sqflite) complete.
class GoRouterHelper {
  final WidgetTester t;
  GoRouterHelper(this.t);

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pump(const Duration(milliseconds: 400));
    }
  }
}
