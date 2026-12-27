import 'dish_item.dart';

/// A batch the user actually cooked: real ingredient weights plus the weighed
/// finished dish (`yieldG`), from which a portion's calories follow.
///
/// Stored in the `recipes` / `recipe_items` tables, which keep their pre-CR-06
/// names; a reusable recipe (template) is a `CookbookRecipe`.
class CookedDish {
  final int? id;
  final String name;
  final double yieldG;
  final double kcalPer100g; // derived: SUM(items.totalKcal) / yieldG * 100
  final String? photoPath;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<DishItem> items;
  /// Cookbook recipe this batch was cooked from ("Cook this"), if any.
  final int? templateId;
  final DateTime? cookedAt;

  const CookedDish({
    this.id,
    required this.name,
    required this.yieldG,
    required this.kcalPer100g,
    this.photoPath,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
    this.templateId,
    this.cookedAt,
  });

  double get totalKcal => items.fold(0.0, (s, i) => s + i.totalKcal);

  // CookedDish-level macro totals: sum of per-item totals, skipping unknown (null)
  // values. Returns null when no ingredient carries that macro.
  static double? _sumMacro(List<DishItem> items, double? Function(DishItem) pick) {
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

  double? get totalProteinG => _sumMacro(items, (i) => i.totalProteinG);
  double? get totalCarbsG => _sumMacro(items, (i) => i.totalCarbsG);
  double? get totalFatG => _sumMacro(items, (i) => i.totalFatG);

  static double computeKcalPer100g(List<DishItem> items, double yieldG) {
    if (yieldG <= 0) return 0;
    final total = items.fold(0.0, (s, i) => s + i.totalKcal);
    return total / yieldG * 100;
  }

  static const _absent = Object();

  CookedDish copyWith({
    Object? id = _absent,
    String? name,
    double? yieldG,
    double? kcalPer100g,
    Object? photoPath = _absent,
    Object? notes = _absent,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<DishItem>? items,
    Object? templateId = _absent,
    Object? cookedAt = _absent,
  }) =>
      CookedDish(
        id: id == _absent ? this.id : id as int?,
        name: name ?? this.name,
        yieldG: yieldG ?? this.yieldG,
        kcalPer100g: kcalPer100g ?? this.kcalPer100g,
        photoPath: photoPath == _absent ? this.photoPath : photoPath as String?,
        notes: notes == _absent ? this.notes : notes as String?,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        items: items ?? this.items,
        templateId:
            templateId == _absent ? this.templateId : templateId as int?,
        cookedAt: cookedAt == _absent ? this.cookedAt : cookedAt as DateTime?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'yield_g': yieldG,
        'kcal_per_100g': kcalPer100g,
        'photo_path': photoPath,
        'notes': notes,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'template_id': templateId,
        'cooked_at': cookedAt?.millisecondsSinceEpoch,
      };

  factory CookedDish.fromMap(Map<String, dynamic> map,
          {List<DishItem> items = const []}) =>
      CookedDish(
        id: map['id'] as int?,
        name: map['name'] as String,
        yieldG: (map['yield_g'] as num).toDouble(),
        kcalPer100g: (map['kcal_per_100g'] as num).toDouble(),
        photoPath: map['photo_path'] as String?,
        notes: map['notes'] as String?,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
        items: items,
        templateId: map['template_id'] as int?,
        cookedAt: map['cooked_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(map['cooked_at'] as int),
      );
}
