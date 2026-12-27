import '../core/services/nutrition_match.dart';
import 'cookbook_ingredient.dart';
import 'cookbook_step.dart';
import 'cooked_dish.dart';
import 'dish_item.dart';
import 'meal_item.dart';

/// Where a cookbook recipe came from.
abstract final class RecipeSourceKind {
  static const manual = 'manual';
  static const url = 'url';
  static const photo = 'photo';
  static const text = 'text';
  static const ai = 'ai';
  static const dish = 'dish';
}

/// A reusable recipe (template): what to buy and how to cook it for
/// [servings] servings. Amounts are grams. Cooking it produces a `CookedDish`
/// with real weights and a weighed yield.
class CookbookRecipe {
  final int? id;
  final String name;
  final String? description;
  final int servings;
  final int? prepMin;
  final int? cookMin;
  final List<String> tags;
  final String? photoPath;
  final String? sourceUrl;
  final String sourceKind;
  final String? notes;
  final bool favorite;

  /// Running average of (cooked yield ÷ raw ingredient weight), CR-06-D.
  final double? learnedYieldRatio;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<CookbookIngredient> ingredients;
  final List<CookbookStep> steps;

  const CookbookRecipe({
    this.id,
    required this.name,
    this.description,
    this.servings = 2,
    this.prepMin,
    this.cookMin,
    this.tags = const [],
    this.photoPath,
    this.sourceUrl,
    this.sourceKind = RecipeSourceKind.manual,
    this.notes,
    this.favorite = false,
    this.learnedYieldRatio,
    required this.createdAt,
    required this.updatedAt,
    this.ingredients = const [],
    this.steps = const [],
  });

  double get totalGrams => ingredients.fold(0.0, (s, i) => s + i.grams);
  double get totalKcal => ingredients.fold(0.0, (s, i) => s + i.totalKcal);

  /// Calories per serving. Needs no cooked yield: a serving is a share of the
  /// whole pot whatever it weighs after cooking.
  double get kcalPerServing => servings <= 0 ? 0 : totalKcal / servings;

  int? get totalMinutes =>
      prepMin == null && cookMin == null ? null : (prepMin ?? 0) + (cookMin ?? 0);

  /// Number of ingredients whose calories are an AI estimate.
  int get estimatedCount => ingredients.where((i) => i.isEstimate).length;

  static double? _sumMacro(
      List<CookbookIngredient> items, double? Function(CookbookIngredient) pick) {
    double sum = 0;
    var any = false;
    for (final i in items) {
      final v = pick(i);
      if (v != null) {
        sum += v;
        any = true;
      }
    }
    return any ? sum : null;
  }

  double? get totalProteinG => _sumMacro(ingredients, (i) => i.totalProteinG);
  double? get totalCarbsG => _sumMacro(ingredients, (i) => i.totalCarbsG);
  double? get totalFatG => _sumMacro(ingredients, (i) => i.totalFatG);

  double? _perServing(double? total) =>
      total == null || servings <= 0 ? null : total / servings;
  double? get proteinPerServingG => _perServing(totalProteinG);
  double? get carbsPerServingG => _perServing(totalCarbsG);
  double? get fatPerServingG => _perServing(totalFatG);

  /// Copy with every ingredient amount rescaled from [servings] to
  /// [targetServings]. The stored recipe is not changed.
  CookbookRecipe scaledTo(int targetServings) {
    if (targetServings == servings || servings <= 0 || targetServings <= 0) {
      return this;
    }
    final ratio = targetServings / servings;
    return copyWith(
      servings: targetServings,
      ingredients: [
        for (final i in ingredients)
          i.copyWith(
            grams: i.grams * ratio,
            // Shown rounded the way a cook measures (½ egg, ¼ tbsp); grams,
            // and so all calories, stay exact.
            displayAmount: i.measure?.scaled(ratio).amount ?? i.displayAmount,
          ),
      ],
    );
  }

  /// Ingredients as cooked-dish rows ("Cook this"): same grams, calories and
  /// macros. Ingredients with no weight (e.g. "salt to taste") are left out.
  List<DishItem> toDishItems() => [
        for (final i in ingredients)
          if (i.grams > 0)
            DishItem(
              name: i.name,
              weightG: i.grams,
              kcalPer100g: i.kcalPer100g,
              totalKcal: i.totalKcal,
              // Dish rows keep database badges; AI estimates become manual.
              source: switch (i.source) {
                'off' || 'swiss_fcd' || 'usda' || 'bls' => i.source,
                _ => 'manual',
              },
              barcode: i.barcode,
              proteinPer100g: i.proteinPer100g,
              carbsPer100g: i.carbsPer100g,
              fatPer100g: i.fatPer100g,
            ),
      ];

  /// [servings] servings as meal rows ("Log a serving"): the ingredients
  /// scaled from the recipe's own servings, without the ones with no weight.
  /// Fractional servings are allowed (0.5 steps in the UI).
  List<MealItem> toMealItems(double servings) {
    final ratio = this.servings > 0 ? servings / this.servings : 0.0;
    return [
      for (final (n, i) in ingredients.where((i) => i.grams > 0).indexed)
        MealItem(
          name: i.name,
          weightG: i.grams * ratio,
          kcalPer100g: i.kcalPer100g,
          totalKcal: i.totalKcal * ratio,
          sortOrder: n,
          nutritionSource: NutritionSource.tryParse(i.source),
          proteinPer100g: i.proteinPer100g,
          carbsPer100g: i.carbsPer100g,
          fatPer100g: i.fatPer100g,
        ),
    ];
  }

  /// A new recipe made from a cooked dish ("Save as recipe"), whose whole
  /// batch made [servings] servings.
  factory CookbookRecipe.fromDish(CookedDish dish, {required int servings}) {
    final now = DateTime.now();
    return CookbookRecipe(
      name: dish.name,
      servings: servings,
      photoPath: dish.photoPath,
      sourceKind: RecipeSourceKind.dish,
      notes: dish.notes,
      learnedYieldRatio: _yieldRatio(dish),
      createdAt: now,
      updatedAt: now,
      ingredients: [
        for (final (n, i) in dish.items.indexed)
          CookbookIngredient(
            name: i.name,
            grams: i.weightG,
            kcalPer100g: i.kcalPer100g,
            proteinPer100g: i.proteinPer100g,
            carbsPer100g: i.carbsPer100g,
            fatPer100g: i.fatPer100g,
            source: i.source,
            barcode: i.barcode,
            sortOrder: n,
          ),
      ],
    );
  }

  static double? _yieldRatio(CookedDish dish) {
    final raw = dish.items.fold<double>(0, (s, i) => s + i.weightG);
    return raw > 0 && dish.yieldG > 0 ? dish.yieldG / raw : null;
  }

  static List<String> parseTags(String? raw) => raw == null || raw.trim().isEmpty
      ? const []
      : raw
          .split(',')
          .map((t) => t.trim().toLowerCase())
          .where((t) => t.isNotEmpty)
          .toSet()
          .toList();

  static const _absent = Object();

  CookbookRecipe copyWith({
    Object? id = _absent,
    String? name,
    Object? description = _absent,
    int? servings,
    Object? prepMin = _absent,
    Object? cookMin = _absent,
    List<String>? tags,
    Object? photoPath = _absent,
    Object? sourceUrl = _absent,
    String? sourceKind,
    Object? notes = _absent,
    bool? favorite,
    Object? learnedYieldRatio = _absent,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<CookbookIngredient>? ingredients,
    List<CookbookStep>? steps,
  }) =>
      CookbookRecipe(
        id: id == _absent ? this.id : id as int?,
        name: name ?? this.name,
        description:
            description == _absent ? this.description : description as String?,
        servings: servings ?? this.servings,
        prepMin: prepMin == _absent ? this.prepMin : prepMin as int?,
        cookMin: cookMin == _absent ? this.cookMin : cookMin as int?,
        tags: tags ?? this.tags,
        photoPath: photoPath == _absent ? this.photoPath : photoPath as String?,
        sourceUrl: sourceUrl == _absent ? this.sourceUrl : sourceUrl as String?,
        sourceKind: sourceKind ?? this.sourceKind,
        notes: notes == _absent ? this.notes : notes as String?,
        favorite: favorite ?? this.favorite,
        learnedYieldRatio: learnedYieldRatio == _absent
            ? this.learnedYieldRatio
            : learnedYieldRatio as double?,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        ingredients: ingredients ?? this.ingredients,
        steps: steps ?? this.steps,
      );

  /// A copy that can be inserted as a new recipe: no ids anywhere.
  CookbookRecipe asNew({required String name, required DateTime now}) =>
      copyWith(
        id: null,
        name: name,
        favorite: false,
        createdAt: now,
        updatedAt: now,
        ingredients: [
          for (final i in ingredients) i.copyWith(id: null, recipeId: null),
        ],
        steps: [for (final s in steps) s.copyWith(id: null, recipeId: null)],
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
        'servings': servings,
        'prep_min': prepMin,
        'cook_min': cookMin,
        'tags': tags.isEmpty ? null : tags.join(','),
        'photo_path': photoPath,
        'source_url': sourceUrl,
        'source_kind': sourceKind,
        'notes': notes,
        'favorite': favorite ? 1 : 0,
        'learned_yield_ratio': learnedYieldRatio,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory CookbookRecipe.fromMap(
    Map<String, dynamic> map, {
    List<CookbookIngredient> ingredients = const [],
    List<CookbookStep> steps = const [],
  }) =>
      CookbookRecipe(
        id: map['id'] as int?,
        name: map['name'] as String,
        description: map['description'] as String?,
        servings: map['servings'] as int? ?? 2,
        prepMin: map['prep_min'] as int?,
        cookMin: map['cook_min'] as int?,
        tags: parseTags(map['tags'] as String?),
        photoPath: map['photo_path'] as String?,
        sourceUrl: map['source_url'] as String?,
        sourceKind: map['source_kind'] as String? ?? RecipeSourceKind.manual,
        notes: map['notes'] as String?,
        favorite: (map['favorite'] as int? ?? 0) == 1,
        learnedYieldRatio: (map['learned_yield_ratio'] as num?)?.toDouble(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
        ingredients: ingredients,
        steps: steps,
      );
}
