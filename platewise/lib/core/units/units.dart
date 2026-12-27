/// Display and input units (CR-08). The database, models, prompts and all
/// calculations stay in grams, kcal and cm: this file only converts at the
/// edge, when a value is shown or typed.
library;

import 'package:intl/intl.dart';

/// Macros (protein, carbs, fat) stay in whole grams in every unit system,
/// as on nutrition labels.
String formatMacroGrams(num grams) => '${grams.round()} g';

enum WeightUnit { metric, imperial }

enum EnergyUnit { kcal, kj }

enum LengthUnit { cm, inch }

abstract final class UnitFactors {
  static const gramsPerOunce = 28.349523125;
  static const ouncesPerPound = 16;
  static const cmPerInch = 2.54;
  static const kjPerKcal = 4.184;
}

/// The user's unit choices (Settings → Units).
class UnitPrefs {
  final WeightUnit weight;
  final EnergyUnit energy;

  /// Null means "follow the weight setting": inches with imperial.
  final LengthUnit? lengthChoice;

  /// Kitchen measures (pcs, tbsp, cup …) for recipes and the fridge (CR-08-C).
  final bool kitchenMeasures;

  const UnitPrefs({
    this.weight = WeightUnit.metric,
    this.energy = EnergyUnit.kcal,
    this.lengthChoice,
    this.kitchenMeasures = false,
  });

  LengthUnit get length =>
      lengthChoice ??
      (weight == WeightUnit.imperial ? LengthUnit.inch : LengthUnit.cm);

  static const _absent = Object();

  UnitPrefs copyWith({
    WeightUnit? weight,
    EnergyUnit? energy,
    Object? lengthChoice = _absent,
    bool? kitchenMeasures,
  }) => UnitPrefs(
    weight: weight ?? this.weight,
    energy: energy ?? this.energy,
    lengthChoice: identical(lengthChoice, _absent)
        ? this.lengthChoice
        : lengthChoice as LengthUnit?,
    kitchenMeasures: kitchenMeasures ?? this.kitchenMeasures,
  );

  // SharedPreferences keys and values, as in the CR-08 spec.
  static const weightKey = 'unit_weight';
  static const energyKey = 'unit_energy';
  static const lengthKey = 'unit_length';
  static const kitchenKey = 'unit_kitchen_measures';

  /// Reads stored values; anything unknown falls back to the default.
  factory UnitPrefs.fromStored({
    String? weight,
    String? energy,
    String? length,
    String? kitchenMeasures,
  }) => UnitPrefs(
    weight: weight == 'imperial' ? WeightUnit.imperial : WeightUnit.metric,
    energy: energy == 'kj' ? EnergyUnit.kj : EnergyUnit.kcal,
    lengthChoice: switch (length) {
      'cm' => LengthUnit.cm,
      'in' => LengthUnit.inch,
      _ => null,
    },
    kitchenMeasures: kitchenMeasures == 'on',
  );

  Map<String, String?> toStored() => {
    weightKey: weight.name,
    energyKey: energy.name,
    lengthKey: switch (lengthChoice) {
      LengthUnit.cm => 'cm',
      LengthUnit.inch => 'in',
      null => null,
    },
    kitchenKey: kitchenMeasures ? 'on' : 'off',
  };

  @override
  bool operator ==(Object other) =>
      other is UnitPrefs &&
      other.weight == weight &&
      other.energy == energy &&
      other.lengthChoice == lengthChoice &&
      other.kitchenMeasures == kitchenMeasures;

  @override
  int get hashCode =>
      Object.hash(weight, energy, lengthChoice, kitchenMeasures);
}

/// How a weight is written: [compact] for lists and labels ("1.2 kg",
/// "1 lb 4 oz"), [editor] for fields, always in the field unit ("1250 g",
/// "20.0 oz").
enum WeightStyle { compact, editor }

/// Turns canonical values into text in the user's units and locale.
class UnitFormatter {
  final UnitPrefs prefs;
  final String locale;

  UnitFormatter(this.prefs, {this.locale = 'en'});

  /// Reads values typed in these units.
  UnitParser get parser => UnitParser(prefs);

  bool get _imperial => prefs.weight == WeightUnit.imperial;
  bool get _kj => prefs.energy == EnergyUnit.kj;

  /// A plain number with up to [decimals] decimals ([fixed]: exactly that
  /// many), no grouping, locale decimal separator.
  String number(num value, {int decimals = 1, bool fixed = false}) {
    final pattern = decimals == 0 ? '0' : '0.${(fixed ? '0' : '#') * decimals}';
    return NumberFormat(pattern, _numberLocale).format(value);
  }

  String get _numberLocale => NumberFormat.localeExists(locale)
      ? locale
      : locale.split(RegExp('[-_]')).first;

  // ── Weight ────────────────────────────────────────────────────────────────

  /// Unit of weight fields: "g" or "oz".
  String get weightUnit => _imperial ? 'oz' : 'g';

  /// Grams → the number a weight field shows.
  double toWeightField(num grams) =>
      _imperial ? grams / UnitFactors.gramsPerOunce : grams.toDouble();

  /// The number a weight field shows → grams.
  double fromWeightField(double value) =>
      _imperial ? value * UnitFactors.gramsPerOunce : value;

  /// A step for +/- buttons and sliders, in grams: [grams] in metric,
  /// [ounces] in imperial.
  double weightStep({required double grams, required double ounces}) =>
      _imperial ? fromWeightField(ounces) : grams;

  /// Field text for [grams], without the unit.
  String weightValue(num grams) =>
      _imperial ? number(toWeightField(grams), fixed: true) : number(grams);

  String weight(num grams, {WeightStyle style = WeightStyle.compact}) {
    if (style == WeightStyle.editor) return '${weightValue(grams)} $weightUnit';
    if (!_imperial) {
      if (grams.abs() >= 1000) return '${number(grams / 1000)} kg';
      final small = grams.abs() < 10 && grams != grams.roundToDouble();
      return '${number(grams, decimals: small ? 1 : 0)} g';
    }
    final oz = toWeightField(grams);
    if (oz.abs() < UnitFactors.ouncesPerPound) return '${number(oz)} oz';
    var lb = oz ~/ UnitFactors.ouncesPerPound;
    var rest = (oz - lb * UnitFactors.ouncesPerPound).round();
    if (rest == UnitFactors.ouncesPerPound) {
      lb++;
      rest = 0;
    }
    return rest == 0 ? '$lb lb' : '$lb lb $rest oz';
  }

  // ── Energy ────────────────────────────────────────────────────────────────

  /// "kcal" or "kJ".
  String get energyUnit => _kj ? 'kJ' : 'kcal';

  /// kcal → the whole number an energy field or label shows.
  int toEnergyField(num kcal) =>
      (_kj ? kcal * UnitFactors.kjPerKcal : kcal).round();

  /// The number an energy field shows → kcal.
  double fromEnergyField(double value) =>
      _kj ? value / UnitFactors.kjPerKcal : value;

  String energyValue(num kcal) => '${toEnergyField(kcal)}';

  String energy(num kcal) => '${energyValue(kcal)} $energyUnit';

  // ── Energy density ───────────────────────────────────────────────────────

  /// What energy densities are per: "100 g" in metric, "oz" in imperial.
  String get densityBasis => _imperial ? 'oz' : '100 g';

  /// "kcal/100 g", "kJ/oz" …: the unit of a density field.
  String get densityUnit => '$energyUnit/$densityBasis';

  /// kcal per 100 g → the number a density field shows.
  double toDensityField(num kcalPer100g) {
    final perBasis = _imperial
        ? kcalPer100g * UnitFactors.gramsPerOunce / 100
        : kcalPer100g.toDouble();
    return _kj ? perBasis * UnitFactors.kjPerKcal : perBasis;
  }

  /// The number a density field shows → kcal per 100 g.
  double fromDensityField(double value) {
    final kcal = _kj ? value / UnitFactors.kjPerKcal : value;
    return _imperial ? kcal * 100 / UnitFactors.gramsPerOunce : kcal;
  }

  /// Field text for a density: whole numbers, one decimal below 10.
  String densityValue(num kcalPer100g) {
    final v = toDensityField(kcalPer100g);
    return number(v, decimals: v.abs() < 10 ? 1 : 0);
  }

  String energyDensity(num kcalPer100g) =>
      '${densityValue(kcalPer100g)} $densityUnit';

  // ── Length ────────────────────────────────────────────────────────────────

  String get lengthUnit => prefs.length == LengthUnit.inch ? 'in' : 'cm';

  double toLengthField(num cm) => prefs.length == LengthUnit.inch
      ? cm / UnitFactors.cmPerInch
      : cm.toDouble();

  double fromLengthField(double value) =>
      prefs.length == LengthUnit.inch ? value * UnitFactors.cmPerInch : value;

  String lengthValue(num cm) => number(toLengthField(cm));

  String length(num cm) => '${lengthValue(cm)} $lengthUnit';
}

/// Reads typed values back into grams, kcal and cm. The single place where
/// input is converted to the canonical units.
///
/// A bare number is read in the field's unit for the user's settings; an
/// explicit unit ("1,2 kg", "20oz", "1 lb 4 oz", "500 kJ") always wins.
/// Both "." and "," are accepted as decimal separator.
class UnitParser {
  final UnitPrefs prefs;
  const UnitParser(this.prefs);

  UnitFormatter get _f => UnitFormatter(prefs);

  static final _numberPattern = RegExp(r'^(\d+(?:[.,]\d*)?|[.,]\d+)$');

  /// "12,5", "12.5", ".5", "3." → the number; anything else → null.
  static double? number(String input) {
    final s = input.trim();
    if (!_numberPattern.hasMatch(s)) return null;
    return double.tryParse(s.replaceAll(',', '.'));
  }

  static final _amount = RegExp(
    r'(\d+(?:[.,]\d*)?|[.,]\d+)\s*([a-zA-Z"]+)?\s*',
    caseSensitive: false,
  );

  /// Splits "1 lb 4 oz" into (1, lb), (4, oz). Null when anything is left
  /// over that isn't an amount.
  static List<(double, String?)>? _amounts(String input) {
    final s = input.trim();
    if (s.isEmpty) return null;
    final out = <(double, String?)>[];
    var pos = 0;
    for (final m in _amount.allMatches(s)) {
      if (m.start != pos) return null;
      pos = m.end;
      out.add((double.parse(m[1]!.replaceAll(',', '.')), m[2]?.toLowerCase()));
    }
    return pos == s.length && out.isNotEmpty ? out : null;
  }

  double? weight(String input) {
    final parts = _amounts(input);
    if (parts == null) return null;
    var grams = 0.0;
    for (final (v, unit) in parts) {
      final factor = switch (unit) {
        null => _f.fromWeightField(1),
        'g' || 'gr' || 'gram' || 'grams' || 'gramm' => 1.0,
        'kg' => 1000.0,
        'oz' => UnitFactors.gramsPerOunce,
        'lb' || 'lbs' => UnitFactors.gramsPerOunce * UnitFactors.ouncesPerPound,
        _ => null,
      };
      if (factor == null) return null;
      grams += v * factor;
    }
    return grams;
  }

  double? energy(String input) {
    final parts = _amounts(input);
    if (parts == null || parts.length != 1) return null;
    final (v, unit) = parts.single;
    return switch (unit) {
      null => _f.fromEnergyField(v),
      'kcal' || 'cal' => v,
      'kj' => v / UnitFactors.kjPerKcal,
      _ => null,
    };
  }

  /// A density typed in the density field's unit → kcal per 100 g.
  double? energyDensity(String input) {
    final v = number(input);
    return v == null ? null : _f.fromDensityField(v);
  }

  double? length(String input) {
    final parts = _amounts(input);
    if (parts == null || parts.length != 1) return null;
    final (v, unit) = parts.single;
    return switch (unit) {
      null => _f.fromLengthField(v),
      'cm' => v,
      'mm' => v / 10,
      'in' || 'inch' || 'inches' || '"' => v * UnitFactors.cmPerInch,
      _ => null,
    };
  }
}
