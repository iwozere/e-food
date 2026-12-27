import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/enums.dart';
import '../../models/meal.dart';
import '../../models/cooked_dish.dart';
import '../../widgets/meal_type_selector.dart';

class LogPortionSheet extends ConsumerStatefulWidget {
  final CookedDish dish;
  const LogPortionSheet({super.key, required this.dish});

  @override
  ConsumerState<LogPortionSheet> createState() => _LogPortionSheetState();
}

class _LogPortionSheetState extends ConsumerState<LogPortionSheet>
    with UnitFields {
  late double _portionG;
  late TextEditingController _ctrl;
  MealType? _mealType;
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _portionG = (widget.dish.yieldG / 2).clamp(25, 9999);
    _ctrl = TextEditingController();
    _mealType = Meal.detectTypeFromTime();
  }

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) =>
      _ctrl.text = units.weightValue(_portionG);

  @override
  void dispose() {
    _ctrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _totalKcal => _portionG / 100 * widget.dish.kcalPer100g;

  // Scales a dish-level macro total (absolute grams over the full yield) down
  // to this portion. Null when the dish has no data for that macro.
  double? _scaleMacro(double? dishTotal) {
    final y = widget.dish.yieldG;
    if (dishTotal == null || y <= 0) return null;
    return _portionG * dishTotal / y;
  }

  /// One +/- tap: 25 g, or 1 oz in imperial.
  void _step(int direction) {
    final step = units.weightStep(grams: 25, ounces: 1);
    final v = (_portionG + direction * step).clamp(0, 9999).toDouble();
    setState(() {
      _portionG = v;
      _ctrl.text = units.weightValue(v);
    });
  }

  Future<void> _log() async {
    setState(() => _saving = true);
    try {
      final meal = Meal(
        createdAt: DateTime.now(),
        photoPath: widget.dish.photoPath ?? '',
        name: widget.dish.name,
        notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
        totalKcal: _totalKcal,
        utensil: Utensil.fork,
        modelUsed: 'recipe',
        mealType: _mealType,
        source: MealSource.recipePortion,
        dishId: widget.dish.id,
        portionG: _portionG,
        totalProteinG: _scaleMacro(widget.dish.totalProteinG),
        totalCarbsG: _scaleMacro(widget.dish.totalCarbsG),
        totalFatG: _scaleMacro(widget.dish.totalFatG),
      );
      await ref.read(mealsRepositoryProvider).insertMeal(meal);
      if (!mounted) return;
      Navigator.pop(context);
      context.go('/history');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.dish;
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(r.name,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            Text(units.energyDensity(r.kcalPer100g),
                style: const TextStyle(color: AppColors.subtle)),
            const SizedBox(height: 20),
            Text(l.logPortionQuestion,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () => _step(-1),
                  icon: const Icon(Icons.remove_circle_outline),
                  color: AppColors.primary,
                ),
                SizedBox(
                  width: 100,
                  child: TextField(
                    controller: _ctrl,
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: const [DecimalInputFormatter()],
                    decoration: InputDecoration(suffixText: units.weightUnit),
                    onChanged: (v) {
                      setState(() =>
                          _portionG = units.parser.weight(v) ?? _portionG);
                    },
                  ),
                ),
                IconButton(
                  onPressed: () => _step(1),
                  icon: const Icon(Icons.add_circle_outline),
                  color: AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                units.energy(_totalKcal),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            MealTypeSelector(
              value: _mealType,
              onChanged: (t) => setState(() => _mealType = t),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              decoration: InputDecoration(labelText: l.resultsNotesLabel),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _log,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child:
                          CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check),
              label: Text(l.logPortionLogMeal),
            ),
          ],
        ),
      ),
    );
  }
}

