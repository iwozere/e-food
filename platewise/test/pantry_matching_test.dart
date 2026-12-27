import 'package:flutter_test/flutter_test.dart';

import 'package:platewise/core/services/food_synonyms.dart';
import 'package:platewise/core/services/pantry_matching.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/dish_item.dart';
import 'package:platewise/models/pantry_item.dart';

final _t0 = DateTime(2026, 12, 1);

PantryItem item(int id, String name, {double? g}) => PantryItem(
      id: id,
      name: name,
      matchKey: normaliseFoodName(name),
      quantityG: g,
      addedAt: _t0,
      updatedAt: _t0,
    );

CookbookRecipe recipe(String name, List<CookbookIngredient> ingredients,
        {int? cookMin, int servings = 2}) =>
    CookbookRecipe(
      name: name,
      servings: servings,
      cookMin: cookMin,
      createdAt: _t0,
      updatedAt: _t0,
      ingredients: ingredients,
    );

CookbookIngredient ing(String name, double grams,
        {double kcal = 100, bool optional = false}) =>
    CookbookIngredient(
        name: name, grams: grams, kcalPer100g: kcal, optional: optional);

void main() {
  group('normaliseFoodName', () {
    final same = <List<String>>[
      ['carrots', 'Karotten', 'Rüebli', '500 g frische Möhren', 'carrot'],
      ['eggs', 'Eier', '2 Ei', 'egg'],
      ['tomatoes', 'Tomaten', 'tomato'],
      ['cream', 'Rahm', 'Sahne', 'heavy cream', 'Vollrahm'],
      ['Hackfleisch', 'minced beef', 'ground beef', '500g Hack'],
      ['bell peppers', 'Peperoni', 'Paprikaschoten'],
      ['Kartoffeln', 'potatoes', 'Erdäpfel'],
      ['chicken breasts', 'Hähnchenbrust', 'Pouletbrust'],
      ['Champignons', 'Pilze', 'mushrooms'],
      ['Olivenöl', 'olive oil'],
      ['Reis', 'rice'],
      ['Lachs', 'salmon'],
      ['2 Zehen Knoblauch', 'garlic'],
    ];
    for (final group in same) {
      test(group.first, () {
        final keys = group.map(normaliseFoodName).toSet();
        expect(keys, hasLength(1), reason: '$group gave $keys');
        expect(keys.single, isNotEmpty);
      });
    }

    test('different foods stay apart', () {
      expect(normaliseFoodName('tomato paste'),
          isNot(normaliseFoodName('tomatoes')));
      expect(normaliseFoodName('Zwiebel'), isNot(normaliseFoodName('Knoblauch')));
    });

    test('foodKeysMatch accepts extra leading words only', () {
      final tomato = normaliseFoodName('tomatoes');
      expect(foodKeysMatch(normaliseFoodName('cherry tomatoes'), tomato), isTrue);
      expect(foodKeysMatch(normaliseFoodName('Kirschtomaten'),
          normaliseFoodName('cherry tomato')), isTrue);
      expect(foodKeysMatch(normaliseFoodName('tomato paste'), tomato), isFalse);
      expect(foodKeysMatch(normaliseFoodName('rote Zwiebel'),
          normaliseFoodName('onion')), isTrue);
      expect(foodKeysMatch('', tomato), isFalse);
    });
  });

  group('matchRecipes', () {
    final pantry = [
      item(1, 'Eier', g: 300),
      item(2, 'Tomaten', g: 100),
      item(3, 'Feta'),
      item(4, 'Spinat', g: 200),
    ];

    test('scores coverage, ignores staples and optional items', () {
      final shakshuka = recipe('Shakshuka', [
        ing('eggs', 240),
        ing('tomatoes', 400),
        ing('onion', 100),
        ing('olive oil', 20), // staple via "oil"
        ing('salt', 2),
        ing('parsley', 5, optional: true),
      ]);
      final m = matchRecipes(
          recipes: [shakshuka], pantry: pantry, staples: defaultPantryStaples);
      expect(m, hasLength(1));
      expect(m.single.have.map((i) => i.name), ['eggs', 'tomatoes']);
      expect(m.single.missing.map((i) => i.name), ['onion']);
      expect(m.single.coverage, closeTo(2 / 3, 1e-9));
      // 100 g of tomatoes at home for 400 g needed.
      expect(m.single.notEnough.map((i) => i.name), ['tomatoes']);
    });

    test('drops recipes under 50 % and sorts best first', () {
      final omelette = recipe('Omelette', [ing('Eier', 180), ing('Feta', 50)]);
      final salad = recipe('Salad', [
        ing('spinach', 100),
        ing('cucumber', 100),
        ing('feta', 50),
        ing('olives', 30),
      ]);
      final curry = recipe('Curry', [
        ing('chicken', 400),
        ing('coconut milk', 400),
        ing('rice', 200),
        ing('spinach', 100),
      ]);
      final m = matchRecipes(
          recipes: [curry, salad, omelette],
          pantry: pantry,
          staples: defaultPantryStaples);
      expect(m.map((r) => r.recipe.name), ['Omelette', 'Salad']);
    });

    test('pinned items raise the score; kcal and time filters apply', () {
      final a = recipe('A', [ing('eggs', 100), ing('onion', 100)]);
      final b = recipe('B', [ing('spinach', 100), ing('onion', 100)]);
      final pinned = matchRecipes(
          recipes: [a, b],
          pantry: pantry,
          staples: const [],
          pinnedIds: {4});
      expect(pinned.first.recipe.name, 'B');
      expect(pinned.first.pinnedUsed, 1);

      final heavy = recipe('Heavy', [ing('eggs', 1000, kcal: 200)]);
      final light = recipe('Light', [ing('eggs', 100, kcal: 200)]);
      final byKcal = matchRecipes(
          recipes: [heavy, light],
          pantry: pantry,
          staples: const [],
          maxKcalPerServing: 500);
      expect(byKcal.first.recipe.name, 'Light');

      final slow = recipe('Slow', [ing('eggs', 100)], cookMin: 90);
      expect(
          matchRecipes(
              recipes: [slow], pantry: pantry, staples: const [], maxMinutes: 30),
          isEmpty);
    });
  });

  test('parseQuickList reads oz and lb', () {
    final e = parseQuickList('1 lb beef; 8oz cheddar');
    expect(e[0].name, 'beef');
    expect(e[0].grams, closeTo(453.6, 0.1));
    expect(e[1].name, 'cheddar');
    expect(e[1].grams, closeTo(226.8, 0.1));
  });

  test('parseQuickList', () {
    expect(
      parseQuickList('eggs, 2 tomatoes, 500g Hackfleisch, feta\n'
          'Milch 1 l; 1,5 kg Kartoffeln\n\n3x yoghurt'),
      [
        (name: 'eggs', grams: null),
        (name: 'tomatoes', grams: null),
        (name: 'Hackfleisch', grams: 500.0),
        (name: 'feta', grams: null),
        (name: 'Milch', grams: 1000.0),
        (name: 'Kartoffeln', grams: 1500.0),
        (name: 'yoghurt', grams: null),
      ],
    );
  });

  test('planPantryDeduction adds up grams per fridge item', () {
    final pantry = [item(1, 'Tomaten', g: 500), item(2, 'Feta')];
    final plan = planPantryDeduction(const [
      DishItem(name: 'tomatoes', weightG: 200, kcalPer100g: 18, totalKcal: 36),
      DishItem(name: 'cherry tomatoes', weightG: 100, kcalPer100g: 18, totalKcal: 18),
      DishItem(name: 'Feta', weightG: 80, kcalPer100g: 260, totalKcal: 208),
      DishItem(name: 'Pasta', weightG: 300, kcalPer100g: 350, totalKcal: 1050),
    ], pantry);
    expect(plan, hasLength(2));
    final tomatoes = plan.firstWhere((u) => u.item.id == 1);
    expect(tomatoes.usedG, 300);
    expect(tomatoes.remainingG, 200);
    final feta = plan.firstWhere((u) => u.item.id == 2);
    expect(feta.remainingG, isNull);
  });

  test('daysUntilExpiry counts calendar days', () {
    final p = item(1, 'Milk').copyWith(expiresOn: DateTime(2026, 12, 28));
    expect(p.daysUntilExpiry(DateTime(2026, 12, 27, 23, 30)), 1);
    expect(p.daysUntilExpiry(DateTime(2026, 12, 29, 8)), -1);
    expect(item(2, 'Salt').daysUntilExpiry(DateTime(2026, 12, 27)), isNull);
  });
}
