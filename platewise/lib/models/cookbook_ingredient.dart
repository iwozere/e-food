/// One ingredient of a [CookbookRecipe], in grams for the recipe's servings.
class CookbookIngredient {
  final int? id;
  final int? recipeId;
  final String name;
  final double grams;
  final double kcalPer100g;
  // Macronutrients per 100 g (null means "unknown", not zero).
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;

  /// manual | off | swiss_fcd | usda | ai_estimate
  final String source;
  final String? barcode;

  /// The line this ingredient was parsed from on import, e.g. "2 large eggs".
  final String? originalText;
  final bool optional;

  /// Heading the ingredient is listed under, e.g. "Sauce".
  final String? groupName;
  final int sortOrder;

  const CookbookIngredient({
    this.id,
    this.recipeId,
    required this.name,
    required this.grams,
    required this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.source = 'manual',
    this.barcode,
    this.originalText,
    this.optional = false,
    this.groupName,
    this.sortOrder = 0,
  });

  double get totalKcal => grams / 100 * kcalPer100g;
  double? get totalProteinG =>
      proteinPer100g == null ? null : grams / 100 * proteinPer100g!;
  double? get totalCarbsG =>
      carbsPer100g == null ? null : grams / 100 * carbsPer100g!;
  double? get totalFatG => fatPer100g == null ? null : grams / 100 * fatPer100g!;

  /// True when the calorie value is the AI's guess rather than a database or
  /// label value, so the UI can ask the user to check it.
  bool get isEstimate => source == 'ai_estimate';

  static const _absent = Object();

  CookbookIngredient copyWith({
    Object? id = _absent,
    Object? recipeId = _absent,
    String? name,
    double? grams,
    double? kcalPer100g,
    Object? proteinPer100g = _absent,
    Object? carbsPer100g = _absent,
    Object? fatPer100g = _absent,
    String? source,
    Object? barcode = _absent,
    Object? originalText = _absent,
    bool? optional,
    Object? groupName = _absent,
    int? sortOrder,
  }) =>
      CookbookIngredient(
        id: id == _absent ? this.id : id as int?,
        recipeId: recipeId == _absent ? this.recipeId : recipeId as int?,
        name: name ?? this.name,
        grams: grams ?? this.grams,
        kcalPer100g: kcalPer100g ?? this.kcalPer100g,
        proteinPer100g: proteinPer100g == _absent
            ? this.proteinPer100g
            : proteinPer100g as double?,
        carbsPer100g:
            carbsPer100g == _absent ? this.carbsPer100g : carbsPer100g as double?,
        fatPer100g: fatPer100g == _absent ? this.fatPer100g : fatPer100g as double?,
        source: source ?? this.source,
        barcode: barcode == _absent ? this.barcode : barcode as String?,
        originalText:
            originalText == _absent ? this.originalText : originalText as String?,
        optional: optional ?? this.optional,
        groupName: groupName == _absent ? this.groupName : groupName as String?,
        sortOrder: sortOrder ?? this.sortOrder,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        if (recipeId != null) 'recipe_id': recipeId,
        'name': name,
        'grams': grams,
        'kcal_per_100g': kcalPer100g,
        'protein_per_100g': proteinPer100g,
        'carbs_per_100g': carbsPer100g,
        'fat_per_100g': fatPer100g,
        'source': source,
        'barcode': barcode,
        'original_text': originalText,
        'optional': optional ? 1 : 0,
        'group_name': groupName,
        'sort_order': sortOrder,
      };

  factory CookbookIngredient.fromMap(Map<String, dynamic> map) =>
      CookbookIngredient(
        id: map['id'] as int?,
        recipeId: map['recipe_id'] as int?,
        name: map['name'] as String,
        grams: (map['grams'] as num).toDouble(),
        kcalPer100g: (map['kcal_per_100g'] as num).toDouble(),
        proteinPer100g: (map['protein_per_100g'] as num?)?.toDouble(),
        carbsPer100g: (map['carbs_per_100g'] as num?)?.toDouble(),
        fatPer100g: (map['fat_per_100g'] as num?)?.toDouble(),
        source: map['source'] as String? ?? 'manual',
        barcode: map['barcode'] as String?,
        originalText: map['original_text'] as String?,
        optional: (map['optional'] as int? ?? 0) == 1,
        groupName: map['group_name'] as String?,
        sortOrder: map['sort_order'] as int? ?? 0,
      );
}
