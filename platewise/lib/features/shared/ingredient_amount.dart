import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_ingredient.dart';
import 'kitchen_measure_text.dart';

/// How much of a recipe ingredient: "2 pcs" over "100 g" when it has a
/// kitchen measure and the setting is on (CR-08-C), otherwise the weight.
/// [extra] (e.g. the calories) joins the small second line, so the widget
/// never takes more than two lines.
class IngredientAmount extends StatelessWidget {
  final CookbookIngredient ingredient;
  final TextStyle style;
  final String? extra;

  const IngredientAmount(
    this.ingredient, {
    super.key,
    required this.style,
    this.extra,
  });

  @override
  Widget build(BuildContext context) {
    final units = context.units;
    final i = ingredient;
    final weight = i.grams > 0 ? units.weight(i.grams) : '—';
    // Measures show only while the setting is on (CR-08-C).
    final m = context.unitPrefs.kitchenMeasures ? i.measure : null;
    final secondary = [if (m != null) weight, ?extra].join(' · ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          m == null
              ? weight
              : formatKitchenMeasure(AppLocalizations.of(context), units, m),
          style: style,
        ),
        if (secondary.isNotEmpty)
          Text(
            secondary,
            style: const TextStyle(fontSize: 12, color: AppColors.subtle),
          ),
      ],
    );
  }
}
