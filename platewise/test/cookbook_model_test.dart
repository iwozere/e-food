import 'package:flutter_test/flutter_test.dart';
import 'package:platewise/core/database/cookbook_repository.dart';
import 'package:platewise/core/services/nutrition_match.dart';
import 'package:platewise/features/cookbook/cookbook_view.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cookbook_step.dart';
import 'package:platewise/models/cooked_dish.dart';
import 'package:platewise/models/dish_item.dart';

final _t0 = DateTime(2026, 12, 1);

CookbookRecipe recipe({
  int? id,
  String name = 'Soup',
  int servings = 4,
  List<CookbookIngredient>? ingredients,
  List<String> tags = const [],
  bool favorite = false,
  DateTime? updatedAt,
}) =>
    CookbookRecipe(
      id: id,
      name: name,
      servings: servings,
      tags: tags,
      favorite: favorite,
      createdAt: _t0,
      updatedAt: updatedAt ?? _t0,
      ingredients: ingredients ??
          const [
            CookbookIngredient(
                name: 'Lentils',
                grams: 400,
                kcalPer100g: 350,
                proteinPer100g: 25,
                source: 'swiss_fcd'),
            CookbookIngredient(
                name: 'Olive oil', grams: 40, kcalPer100g: 884, source: 'usda'),
            CookbookIngredient(
                name: 'Salt',
                grams: 0,
                kcalPer100g: 0,
                optional: true,
                source: 'ai_estimate'),
          ],
    );

void main() {
  group('CookbookRecipe', () {
    test('toMealItems scales to fractional servings and drops 0 g rows', () {
      // 4 servings → 1.5 servings: ratio 0.375.
      final items = recipe().toMealItems(1.5);
      expect(items.map((i) => i.name), ['Lentils', 'Olive oil']);
      expect(items[0].weightG, closeTo(150, 1e-9));
      expect(items[0].totalKcal, closeTo(525, 1e-9));
      expect(items[0].totalProteinG, closeTo(37.5, 1e-9));
      expect(items[1].weightG, closeTo(15, 1e-9));
      expect(items[1].nutritionSource, NutritionSource.usda);
      expect(items.map((i) => i.sortOrder), [0, 1]);
      final total = items.fold<double>(0, (s, i) => s + i.totalKcal);
      expect(total, closeTo(recipe().kcalPerServing * 1.5, 1e-9));
    });

    test('fromDish copies the ingredients and learns the yield', () {
      final dish = CookedDish(
        id: 7,
        name: 'Stew',
        yieldG: 900,
        kcalPer100g: 100,
        photoPath: '/p/stew.jpg',
        notes: 'spicy',
        createdAt: _t0,
        updatedAt: _t0,
        items: const [
          DishItem(
              name: 'Beef',
              weightG: 600,
              kcalPer100g: 150,
              totalKcal: 900,
              source: 'off',
              barcode: '123',
              proteinPer100g: 20),
          DishItem(name: 'Onion', weightG: 400, kcalPer100g: 0, totalKcal: 0),
        ],
      );
      final r = CookbookRecipe.fromDish(dish, servings: 3);
      expect(r.id, isNull);
      expect(r.name, 'Stew');
      expect(r.servings, 3);
      expect(r.sourceKind, RecipeSourceKind.dish);
      expect(r.photoPath, '/p/stew.jpg');
      expect(r.notes, 'spicy');
      expect(r.learnedYieldRatio, closeTo(0.9, 1e-9));
      expect(r.ingredients.map((i) => i.name), ['Beef', 'Onion']);
      expect(r.ingredients.first.source, 'off');
      expect(r.ingredients.first.barcode, '123');
      expect(r.ingredients.first.proteinPer100g, 20);
      expect(r.kcalPerServing, closeTo(300, 1e-9));
    });

    test('kcal per serving is total over servings, no yield needed', () {
      final r = recipe();
      expect(r.totalKcal, closeTo(1400 + 353.6, 1e-9));
      expect(r.kcalPerServing, closeTo((1400 + 353.6) / 4, 1e-9));
      expect(r.totalGrams, 440);
    });

    test('macros skip unknown values and are null when none known', () {
      final r = recipe();
      expect(r.totalProteinG, 100); // only lentils carry protein
      expect(r.proteinPerServingG, 25);
      expect(r.totalFatG, isNull);
      expect(r.fatPerServingG, isNull);
    });

    test('scaledTo rescales grams and keeps calories per serving', () {
      final r = recipe();
      final s = r.scaledTo(2);
      expect(s.servings, 2);
      expect(s.ingredients.first.grams, 200);
      expect(s.kcalPerServing, closeTo(r.kcalPerServing, 1e-9));
      expect(r.ingredients.first.grams, 400, reason: 'original unchanged');
      expect(identical(r.scaledTo(4), r), isTrue);
    });

    test('toDishItems drops weightless rows and maps sources to dish badges',
        () {
      final items = recipe().toDishItems();
      expect(items.map((i) => i.name), ['Lentils', 'Olive oil']);
      expect(items[0].source, 'swiss_fcd');
      expect(items[1].source, 'manual', reason: 'usda has no dish badge');
      expect(items[0].totalKcal, 1400);
      expect(items[0].proteinPer100g, 25);
    });

    test('estimatedCount counts AI-estimated ingredients', () {
      expect(recipe().estimatedCount, 1);
    });

    test('parseTags normalises, dedupes and drops blanks', () {
      expect(CookbookRecipe.parseTags(' Dinner, quick,,dinner '),
          ['dinner', 'quick']);
      expect(CookbookRecipe.parseTags(null), isEmpty);
    });

    test('map round trip keeps every field', () {
      final r = recipe(id: 7, tags: ['dinner'], favorite: true).copyWith(
        description: 'Warming',
        prepMin: 10,
        cookMin: 30,
        sourceUrl: 'https://example.com/soup',
        sourceKind: RecipeSourceKind.url,
        learnedYieldRatio: 0.9,
      );
      final back = CookbookRecipe.fromMap(r.toMap());
      expect(back.id, 7);
      expect(back.tags, ['dinner']);
      expect(back.favorite, isTrue);
      expect(back.description, 'Warming');
      expect(back.totalMinutes, 40);
      expect(back.sourceUrl, 'https://example.com/soup');
      expect(back.sourceKind, 'url');
      expect(back.learnedYieldRatio, 0.9);
    });

    test('asNew clears ids on the recipe, ingredients and steps', () {
      final r = recipe(id: 3).copyWith(
        ingredients: [
          const CookbookIngredient(
              id: 11, recipeId: 3, name: 'A', grams: 1, kcalPer100g: 1),
        ],
        steps: [const CookbookStep(id: 5, recipeId: 3, text: 'Stir')],
        favorite: true,
      );
      final copy = r.asNew(name: 'Soup (copy)', now: DateTime(2027));
      expect(copy.id, isNull);
      expect(copy.favorite, isFalse);
      expect(copy.ingredients.single.id, isNull);
      expect(copy.ingredients.single.recipeId, isNull);
      expect(copy.steps.single.id, isNull);
    });
  });

  test('learned yield ratio is an exponential moving average', () {
    expect(CookbookRepository.nextYieldRatio(null, 0.8), 0.8);
    expect(CookbookRepository.nextYieldRatio(0.8, 1.1), closeTo(0.9, 1e-9));
  });

  group('filterRecipes', () {
    final all = [
      recipe(id: 1, name: 'Lentil soup', tags: ['dinner'], updatedAt: DateTime(2026, 1, 1)),
      recipe(
          id: 2,
          name: 'Porridge',
          tags: ['breakfast'],
          favorite: true,
          updatedAt: DateTime(2025, 1, 1),
          ingredients: const [
            CookbookIngredient(name: 'Oats', grams: 80, kcalPer100g: 370),
          ]),
      recipe(id: 3, name: 'Apple pie', updatedAt: DateTime(2026, 6, 1)),
    ];

    test('favourites first, then most recent', () {
      expect(filterRecipes(all).map((r) => r.id), [2, 3, 1]);
    });

    test('searches names and ingredient names', () {
      expect(filterRecipes(all, query: 'oats').map((r) => r.id), [2]);
      expect(filterRecipes(all, query: 'LENTIL').map((r) => r.id), [3, 1],
          reason: 'apple pie uses the default lentil ingredients too');
    });

    test('filters by tag and sorts by name', () {
      expect(filterRecipes(all, tag: 'dinner').map((r) => r.id), [1]);
      expect(
          filterRecipes(all, sort: CookbookSort.name).map((r) => r.name),
          ['Porridge', 'Apple pie', 'Lentil soup']);
    });
  });
}
