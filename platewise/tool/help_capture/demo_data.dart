// Invented demo content for the help screenshots and recordings (CR-10).
// Shared by tool/help_capture/stills_test.dart and
// integration_test/help_scenes_test.dart.
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/database/cooked_dishes_repository.dart';
import 'package:platewise/core/database/meals_repository.dart';
import 'package:platewise/core/database/pantry_repository.dart';
import 'package:platewise/core/database/products_repository.dart';
import 'package:platewise/models/analysis_result.dart';
import 'package:platewise/models/cached_product.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cookbook_step.dart';
import 'package:platewise/models/cooked_dish.dart';
import 'package:platewise/models/dish_item.dart';
import 'package:platewise/models/enums.dart';
import 'package:platewise/models/meal.dart';
import 'package:platewise/models/meal_item.dart';
import 'package:platewise/models/pantry_item.dart';

/// A barcode that no real product uses (GS1 prefix 400, all zeros).
const demoBarcode = '4000000000017';

/// Demo content per language. Everything here is invented.
class Demo {
  final String lang;
  const Demo(this.lang);
  bool get de => lang == 'de';
  String t(String en, String de) => this.de ? de : en;
}

Future<({int recipeId, int dishId})> seedDemo(
  Demo d, {
  required String recipePhoto,
}) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  // ── Meals over the last two weeks ────────────────────────────────────────
  final meals = MealsRepository();
  final week = [
    (
      d.t('Oatmeal with berries', 'Haferbrei mit Beeren'),
      MealType.breakfast,
      380.0,
      8,
    ),
    (d.t('Chicken salad', 'Hähnchensalat'), MealType.lunch, 540.0, 13),
    (
      d.t('Salmon, rice and broccoli', 'Lachs, Reis und Brokkoli'),
      MealType.dinner,
      690.0,
      19,
    ),
    (d.t('Greek yoghurt', 'Griechischer Joghurt'), MealType.snack, 160.0, 16),
  ];
  for (var day = 13; day >= 0; day--) {
    final date = today.subtract(Duration(days: day));
    if (day == 9 || day == 4) continue; // a few gaps make the chart honest
    for (final (i, (name, type, kcal, hour)) in week.indexed) {
      if (day == 0 && hour > 14) continue; // today is still in progress
      final jitter = ((day * 37 + i * 11) % 9 - 4) * 12.0;
      await meals.insertMeal(
        Meal(
          createdAt: date.add(Duration(hours: hour, minutes: 10 + i)),
          photoPath: '',
          name: name,
          totalKcal: kcal + jitter,
          utensil: Utensil.fork,
          scaleConf: 'high',
          modelUsed: 'demo',
          mealType: type,
          starred: i == 2 && day < 3,
          totalProteinG: kcal * 0.06,
          totalCarbsG: kcal * 0.11,
          totalFatG: kcal * 0.035,
          items: [
            MealItem(
              name: name,
              weightG: kcal / 1.4,
              kcalPer100g: 140,
              totalKcal: kcal,
              proteinPer100g: 8,
              carbsPer100g: 15,
              fatPer100g: 5,
            ),
          ],
        ),
      );
    }
  }

  // ── A recipe with steps and a timer ──────────────────────────────────────
  final recipeId = await CookbookRepository().insertRecipe(
    CookbookRecipe(
      name: 'Shakshuka',
      description: d.t(
        'Eggs poached in a spicy tomato and pepper sauce.',
        'Eier in würziger Tomaten-Paprika-Sauce.',
      ),
      servings: 2,
      prepMin: 10,
      cookMin: 20,
      tags: [d.t('breakfast', 'Frühstück'), d.t('vegetarian', 'vegetarisch')],
      favorite: true,
      photoPath: recipePhoto,
      createdAt: today,
      updatedAt: today,
      ingredients: [
        CookbookIngredient(
          name: d.t('Eggs', 'Eier'),
          grams: 200,
          kcalPer100g: 143,
          proteinPer100g: 12.6,
          carbsPer100g: 0.7,
          fatPer100g: 9.5,
        ),
        CookbookIngredient(
          name: d.t('Canned tomatoes', 'Dosentomaten'),
          grams: 400,
          kcalPer100g: 32,
          proteinPer100g: 1.6,
          carbsPer100g: 5.6,
          fatPer100g: 0.3,
        ),
        CookbookIngredient(
          name: d.t('Red pepper', 'Rote Paprika'),
          grams: 150,
          kcalPer100g: 31,
          proteinPer100g: 1,
          carbsPer100g: 6,
          fatPer100g: 0.3,
        ),
        CookbookIngredient(
          name: d.t('Onion', 'Zwiebel'),
          grams: 80,
          kcalPer100g: 40,
          proteinPer100g: 1.1,
          carbsPer100g: 9.3,
          fatPer100g: 0.1,
        ),
        CookbookIngredient(
          name: d.t('Olive oil', 'Olivenöl'),
          grams: 15,
          kcalPer100g: 884,
          fatPer100g: 100,
        ),
        CookbookIngredient(
          name: 'Feta',
          grams: 50,
          kcalPer100g: 264,
          proteinPer100g: 14,
          carbsPer100g: 4,
          fatPer100g: 21,
          optional: true,
        ),
      ],
      steps: [
        CookbookStep(
          sortOrder: 0,
          text: d.t(
            'Fry the onion and pepper in the oil until soft.',
            'Zwiebel und Paprika im Öl weich braten.',
          ),
          timerSeconds: 300,
        ),
        CookbookStep(
          sortOrder: 1,
          text: d.t(
            'Add the tomatoes and simmer for 10 minutes until the sauce thickens.',
            'Tomaten dazugeben und 10 Minuten köcheln lassen, bis die Sauce eindickt.',
          ),
          timerSeconds: 600,
        ),
        CookbookStep(
          sortOrder: 2,
          text: d.t(
            'Make four hollows, crack in the eggs, cover and cook for 6 minutes.',
            'Vier Mulden formen, die Eier hineingeben, abdecken und 6 Minuten garen.',
          ),
          timerSeconds: 360,
        ),
        CookbookStep(
          sortOrder: 3,
          text: d.t(
            'Crumble the feta on top and serve.',
            'Feta darüberbröseln und servieren.',
          ),
        ),
      ],
    ),
  );
  await CookbookRepository().insertRecipe(
    CookbookRecipe(
      name: d.t('Tomato pasta', 'Tomatenpasta'),
      servings: 2,
      cookMin: 15,
      createdAt: today.subtract(const Duration(days: 3)),
      updatedAt: today.subtract(const Duration(days: 3)),
      ingredients: [
        CookbookIngredient(
          name: d.t('Pasta', 'Nudeln'),
          grams: 200,
          kcalPer100g: 358,
        ),
        CookbookIngredient(
          name: d.t('Canned tomatoes', 'Dosentomaten'),
          grams: 400,
          kcalPer100g: 32,
        ),
        CookbookIngredient(
          name: d.t('Garlic', 'Knoblauch'),
          grams: 6,
          kcalPer100g: 149,
        ),
        CookbookIngredient(
          name: d.t('Parmesan', 'Parmesan'),
          grams: 30,
          kcalPer100g: 392,
        ),
      ],
    ),
  );

  // ── A cooked dish ────────────────────────────────────────────────────────
  final dishItems = [
    DishItem(
      name: d.t('Lentils, dry', 'Linsen, trocken'),
      weightG: 250,
      kcalPer100g: 352,
      totalKcal: 880,
    ),
    DishItem(
      name: d.t('Carrots', 'Karotten'),
      weightG: 300,
      kcalPer100g: 41,
      totalKcal: 123,
    ),
    DishItem(
      name: d.t('Onion', 'Zwiebel'),
      weightG: 150,
      kcalPer100g: 40,
      totalKcal: 60,
    ),
    DishItem(
      name: d.t('Vegetable stock', 'Gemüsebrühe'),
      weightG: 1200,
      kcalPer100g: 5,
      totalKcal: 60,
    ),
    DishItem(
      name: d.t('Olive oil', 'Olivenöl'),
      weightG: 20,
      kcalPer100g: 884,
      totalKcal: 177,
    ),
  ];
  final dishKcal = dishItems.fold(0.0, (s, i) => s + i.totalKcal);
  final dishId = await CookedDishesRepository().insertDish(
    CookedDish(
      name: d.t('Lentil soup', 'Linsensuppe'),
      yieldG: 1750,
      kcalPer100g: dishKcal / 1750 * 100,
      createdAt: today.subtract(const Duration(days: 1)),
      updatedAt: today.subtract(const Duration(days: 1)),
      items: dishItems,
    ),
  );

  // ── The fridge ───────────────────────────────────────────────────────────
  final pantry = PantryRepository();
  PantryItem item(
    String name,
    PantryLocation loc, {
    double? g,
    int? expiresInDays,
  }) => PantryItem(
    name: name,
    matchKey: '',
    quantityG: g,
    location: loc,
    expiresOn: expiresInDays == null
        ? null
        : today.add(Duration(days: expiresInDays)),
    addedAt: today,
    updatedAt: today,
  );
  for (final i in [
    item(d.t('Eggs', 'Eier'), PantryLocation.fridge, g: 360, expiresInDays: 9),
    item('Feta', PantryLocation.fridge, g: 150, expiresInDays: 1),
    item(
      d.t('Red pepper', 'Rote Paprika'),
      PantryLocation.fridge,
      g: 300,
      expiresInDays: 4,
    ),
    item(
      d.t('Greek yoghurt', 'Griechischer Joghurt'),
      PantryLocation.fridge,
      g: 500,
      expiresInDays: 6,
    ),
    item(d.t('Spinach', 'Spinat'), PantryLocation.freezer, g: 450),
    item(d.t('Canned tomatoes', 'Dosentomaten'), PantryLocation.pantry, g: 800),
    item(d.t('Onion', 'Zwiebel'), PantryLocation.pantry),
    item(d.t('Pasta', 'Nudeln'), PantryLocation.pantry, g: 500),
  ]) {
    await pantry.addOrMerge(i);
  }

  // ── A product in the barcode cache, so no lookup is needed ───────────────
  await ProductsRepository().upsert(
    CachedProduct(
      barcode: demoBarcode,
      name: d.t('Organic oat drink', 'Bio-Haferdrink'),
      brand: d.t('Green Valley', 'Grüntal'),
      packSizeG: 1000,
      kcalPer100g: 46,
      proteinG: 1,
      carbsG: 6.7,
      fatG: 1.5,
      source: 'off',
      fetchedAt: now.millisecondsSinceEpoch,
    ),
  );

  return (recipeId: recipeId, dishId: dishId);
}

AnalysisResult demoAnalysis(Demo d) {
  MealItem it(String name, double g, double per100) => MealItem(
    name: name,
    weightG: g,
    kcalPer100g: per100,
    totalKcal: g * per100 / 100,
  );
  final items = [
    it(d.t('Grilled salmon', 'Gegrillter Lachs'), 150, 206),
    it(d.t('Basmati rice', 'Basmatireis'), 180, 130),
    it(d.t('Broccoli', 'Brokkoli'), 110, 35),
    it(d.t('Lemon butter sauce', 'Zitronen-Butter-Sauce'), 25, 420),
  ];
  return AnalysisResult(
    utensilDetected: true,
    scaleConfidence: 'high',
    items: items,
    totalKcal: items.fold(0.0, (s, i) => s + i.totalKcal),
    photoPath: '',
    utensil: 'fork',
  );
}
