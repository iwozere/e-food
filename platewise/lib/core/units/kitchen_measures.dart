/// Kitchen measures for recipe ingredients and fridge items (CR-08-C):
/// pieces, spoons, cups, ml and pinches. Pure Dart.
///
/// Grams stay the source of truth: `grams = amount × gramsPerUnit`. A measure
/// is only how an amount is shown and typed.
library;

import '../services/food_synonyms.dart';

enum KitchenUnit {
  pcs,
  tsp,
  tbsp,
  cup,
  ml,
  pinch;

  /// The stored value ('pcs', 'tbsp' …), or null for an unknown one.
  static KitchenUnit? fromDb(String? value) {
    for (final u in values) {
      if (u.name == value) return u;
    }
    return null;
  }

  bool get isVolume => this == tsp || this == tbsp || this == cup || this == ml;
}

/// How an amount is shown: [amount] [unit], each worth [gramsPerUnit] g.
class KitchenMeasure {
  final KitchenUnit unit;
  final double amount;
  final double gramsPerUnit;

  const KitchenMeasure(this.unit, this.amount, this.gramsPerUnit);

  double get grams => amount * gramsPerUnit;

  /// Reads the three stored columns; null unless all three make sense.
  static KitchenMeasure? fromStored(
    String? unit,
    double? amount,
    double? gramsPerUnit,
  ) {
    final u = KitchenUnit.fromDb(unit);
    if (u == null || amount == null || gramsPerUnit == null) return null;
    if (amount <= 0 || gramsPerUnit <= 0) return null;
    return KitchenMeasure(u, amount, gramsPerUnit);
  }

  /// The same measure scaled by [factor], rounded the way a cook measures:
  /// pieces to ½, spoons and cups to ¼, ml to whole, pinches to whole (at
  /// least one).
  KitchenMeasure scaled(double factor) => KitchenMeasure(
    unit,
    roundKitchenAmount(unit, amount * factor),
    gramsPerUnit,
  );

  @override
  bool operator ==(Object other) =>
      other is KitchenMeasure &&
      other.unit == unit &&
      other.amount == amount &&
      other.gramsPerUnit == gramsPerUnit;

  @override
  int get hashCode => Object.hash(unit, amount, gramsPerUnit);
}

double roundKitchenAmount(KitchenUnit unit, double amount) {
  double to(double step, {double min = 0}) {
    final r = (amount / step).round() * step;
    return r < min ? min : r;
  }

  return switch (unit) {
    KitchenUnit.pcs => to(0.5, min: 0.5),
    KitchenUnit.tsp ||
    KitchenUnit.tbsp ||
    KitchenUnit.cup => to(0.25, min: 0.25),
    KitchenUnit.ml => to(1, min: 1),
    KitchenUnit.pinch => to(1, min: 1),
  };
}

/// The bundled conversion table (`assets/data/kitchen_measures.json`).
class KitchenMeasuresTable {
  final Map<String, double> volumesMl;
  final double pinchG;

  /// Normalised food key → g/ml, and → g per piece.
  final Map<String, double> _densities;
  final Map<String, double> _pieces;

  KitchenMeasuresTable({
    required this.volumesMl,
    required this.pinchG,
    required Map<String, double> densities,
    required Map<String, double> pieces,
  }) : _densities = _normalised(densities),
       _pieces = _normalised(pieces);

  factory KitchenMeasuresTable.fromJson(Map<String, dynamic> json) {
    Map<String, double> nums(Object? m) => {
      for (final MapEntry(:key, :value) in (m as Map<String, dynamic>).entries)
        key: (value as num).toDouble(),
    };
    return KitchenMeasuresTable(
      volumesMl: nums(json['volumes_ml']),
      pinchG: (json['pinch_g'] as num).toDouble(),
      densities: nums(json['densities']),
      pieces: nums(json['pieces']),
    );
  }

  static Map<String, double> _normalised(Map<String, double> byKeyword) => {
    for (final MapEntry(:key, :value) in byKeyword.entries)
      normaliseFoodName(key): value,
  };

  /// ml in a cup: 240 (US) in the United States and for plain English, the
  /// 250 ml metric cup elsewhere.
  double cupMl(String locale) {
    final parts = locale.split(RegExp('[-_]'));
    final country = parts.length > 1 ? parts.last.toUpperCase() : null;
    final us = country == null ? parts.first == 'en' : country == 'US';
    return us ? volumesMl['cup']! : volumesMl['cup_metric']!;
  }

  double? volumeMl(KitchenUnit unit, String locale) => switch (unit) {
    KitchenUnit.cup => cupMl(locale),
    KitchenUnit.tsp ||
    KitchenUnit.tbsp ||
    KitchenUnit.ml => volumesMl[unit.name],
    _ => null,
  };

  /// g/ml for [foodName], or null when the table doesn't know it.
  double? density(String foodName) => _lookup(_densities, foodName);

  /// Grams per piece for [foodName], or null when the table doesn't know it.
  double? pieceWeight(String foodName) => _lookup(_pieces, foodName);

  /// Grams in one [unit] of [foodName], or null: then the user is asked.
  /// No silent guessing, so an unknown food has no default density.
  double? gramsPerUnit(
    KitchenUnit unit,
    String foodName, {
    required String locale,
  }) {
    switch (unit) {
      case KitchenUnit.pcs:
        return pieceWeight(foodName);
      case KitchenUnit.pinch:
        return pinchG;
      case KitchenUnit.tsp:
      case KitchenUnit.tbsp:
      case KitchenUnit.cup:
      case KitchenUnit.ml:
        final d = density(foodName);
        final ml = volumeMl(unit, locale);
        return d == null || ml == null ? null : d * ml;
    }
  }

  /// The table key that best names [foodName]: the key itself, or the
  /// longest key the name ends with ("cherry tomatoes" → "cherry tomato",
  /// "olive oil" → "oil"). A more specific key never stands in for a general
  /// name ("tomato" is not a "cherry tomato").
  static double? _lookup(Map<String, double> table, String foodName) {
    final food = normaliseFoodName(foodName);
    if (food.isEmpty) return null;
    final exact = table[food];
    if (exact != null) return exact;
    String? best;
    for (final key in table.keys) {
      if (food.endsWith(' $key') &&
          (best == null || key.length > best.length)) {
        best = key;
      }
    }
    return best == null ? null : table[best];
  }
}
