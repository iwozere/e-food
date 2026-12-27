import '../../core/units/kitchen_measures.dart';
import '../../core/units/units.dart';
import '../../l10n/app_localizations.dart';

/// "pcs", "EL" …: a kitchen unit in the app's language.
String kitchenUnitLabel(AppLocalizations l, KitchenUnit unit) => switch (unit) {
  KitchenUnit.pcs => l.measurePcs,
  KitchenUnit.tsp => l.measureTsp,
  KitchenUnit.tbsp => l.measureTbsp,
  KitchenUnit.cup => l.measureCup,
  KitchenUnit.ml => l.measureMl,
  KitchenUnit.pinch => l.measurePinch,
};

/// "2 pcs", "1.5 EL", "0.25 cup".
String formatKitchenMeasure(
  AppLocalizations l,
  UnitFormatter units,
  KitchenMeasure m,
) => '${units.number(m.amount, decimals: 2)} ${kitchenUnitLabel(l, m.unit)}';
