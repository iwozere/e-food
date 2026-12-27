import '../core/units/kitchen_measures.dart';

/// Where a fridge item is kept.
enum PantryLocation {
  fridge,
  freezer,
  pantry;

  static PantryLocation parse(String? s) => PantryLocation.values.firstWhere(
    (e) => e.name == s,
    orElse: () => PantryLocation.fridge,
  );
}

/// How a fridge item was added.
abstract final class PantrySource {
  static const photo = 'photo';
  static const manual = 'manual';
  static const barcode = 'barcode';
}

/// A product at home (CR-07). Grams are optional: null means "have some,
/// amount unknown". Calories are optional too; matching only needs the name.
class PantryItem {
  final int? id;
  final String name;

  /// [normaliseFoodName] of [name]; items are matched on it.
  final String matchKey;
  final double? quantityG;
  final PantryLocation location;
  final String source;
  final String? barcode;
  final double? kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;
  final DateTime? expiresOn;
  final DateTime addedAt;
  final DateTime updatedAt;

  /// Kitchen measure the amount is shown in (CR-08-C), e.g. pcs at 50 g each.
  /// [quantityG] stays the source of truth: the shown amount is always
  /// `quantityG / gramsPerUnit`, so merges and the after-cooking update never
  /// leave it stale.
  final String? displayUnit;
  final double? gramsPerUnit;

  const PantryItem({
    this.id,
    required this.name,
    required this.matchKey,
    this.quantityG,
    this.location = PantryLocation.fridge,
    this.source = PantrySource.manual,
    this.barcode,
    this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.expiresOn,
    required this.addedAt,
    required this.updatedAt,
    this.displayUnit,
    this.gramsPerUnit,
  });

  /// The amount as a kitchen measure ("2 pcs"), or null to show grams.
  KitchenMeasure? get measure {
    final q = quantityG, gpu = gramsPerUnit;
    if (q == null || gpu == null || gpu <= 0) return null;
    return KitchenMeasure.fromStored(displayUnit, q / gpu, gpu);
  }

  /// Whole days from [today] to the expiry date (0 = today, negative =
  /// expired), or null without a date.
  int? daysUntilExpiry(DateTime today) {
    final e = expiresOn;
    if (e == null) return null;
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(e.year, e.month, e.day);
    return (b.difference(a).inHours / 24).round();
  }

  static const _absent = Object();

  /// Accepts ints too: `copyWith(quantityG: 400)`.
  static double? _toDouble(Object? v) => (v as num?)?.toDouble();

  PantryItem copyWith({
    Object? id = _absent,
    String? name,
    String? matchKey,
    Object? quantityG = _absent,
    PantryLocation? location,
    String? source,
    Object? barcode = _absent,
    Object? kcalPer100g = _absent,
    Object? proteinPer100g = _absent,
    Object? carbsPer100g = _absent,
    Object? fatPer100g = _absent,
    Object? expiresOn = _absent,
    DateTime? addedAt,
    DateTime? updatedAt,
    Object? displayUnit = _absent,
    Object? gramsPerUnit = _absent,
  }) => PantryItem(
    id: id == _absent ? this.id : id as int?,
    name: name ?? this.name,
    matchKey: matchKey ?? this.matchKey,
    quantityG: quantityG == _absent ? this.quantityG : _toDouble(quantityG),
    location: location ?? this.location,
    source: source ?? this.source,
    barcode: barcode == _absent ? this.barcode : barcode as String?,
    kcalPer100g: kcalPer100g == _absent
        ? this.kcalPer100g
        : _toDouble(kcalPer100g),
    proteinPer100g: proteinPer100g == _absent
        ? this.proteinPer100g
        : _toDouble(proteinPer100g),
    carbsPer100g: carbsPer100g == _absent
        ? this.carbsPer100g
        : _toDouble(carbsPer100g),
    fatPer100g: fatPer100g == _absent ? this.fatPer100g : _toDouble(fatPer100g),
    expiresOn: expiresOn == _absent ? this.expiresOn : expiresOn as DateTime?,
    addedAt: addedAt ?? this.addedAt,
    updatedAt: updatedAt ?? this.updatedAt,
    displayUnit: displayUnit == _absent
        ? this.displayUnit
        : displayUnit as String?,
    gramsPerUnit: gramsPerUnit == _absent
        ? this.gramsPerUnit
        : _toDouble(gramsPerUnit),
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'match_key': matchKey,
    'quantity_g': quantityG,
    'location': location.name,
    'source': source,
    'barcode': barcode,
    'kcal_per_100g': kcalPer100g,
    'protein_per_100g': proteinPer100g,
    'carbs_per_100g': carbsPer100g,
    'fat_per_100g': fatPer100g,
    'expires_on': expiresOn?.millisecondsSinceEpoch,
    'added_at': addedAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'display_unit': measure == null ? null : displayUnit,
    'display_amount': measure?.amount,
    'grams_per_unit': measure == null ? null : gramsPerUnit,
  };

  factory PantryItem.fromMap(Map<String, dynamic> m) => PantryItem(
    id: m['id'] as int?,
    name: m['name'] as String,
    matchKey: m['match_key'] as String,
    quantityG: (m['quantity_g'] as num?)?.toDouble(),
    location: PantryLocation.parse(m['location'] as String?),
    source: m['source'] as String? ?? PantrySource.manual,
    barcode: m['barcode'] as String?,
    kcalPer100g: (m['kcal_per_100g'] as num?)?.toDouble(),
    proteinPer100g: (m['protein_per_100g'] as num?)?.toDouble(),
    carbsPer100g: (m['carbs_per_100g'] as num?)?.toDouble(),
    fatPer100g: (m['fat_per_100g'] as num?)?.toDouble(),
    expiresOn: m['expires_on'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(m['expires_on'] as int),
    addedAt: DateTime.fromMillisecondsSinceEpoch(m['added_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
    displayUnit: m['display_unit'] as String?,
    gramsPerUnit: (m['grams_per_unit'] as num?)?.toDouble(),
  );
}
