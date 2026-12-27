import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/units/unit_scope.dart';

/// The big primary-coloured "NNNN kcal" (or kJ) banner shown at the top of the results
/// and meal-edit screens. Shared so the two stay visually identical.
class TotalBanner extends StatelessWidget {
  final double totalKcal;
  const TotalBanner({super.key, required this.totalKcal});

  @override
  Widget build(BuildContext context) {
    final units = context.units;
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Text(
            units.energyValue(totalKcal),
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 56,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            units.energyUnit,
            style: const TextStyle(color: Colors.white70, fontSize: 18),
          ),
        ],
      ),
    );
  }
}
