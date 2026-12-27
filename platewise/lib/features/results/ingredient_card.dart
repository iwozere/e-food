import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/meal_item.dart';

class IngredientCard extends StatefulWidget {
  final MealItem item;
  final ValueChanged<MealItem> onChanged;
  final VoidCallback onDelete;
  final bool isEdited;

  const IngredientCard({
    super.key,
    required this.item,
    required this.onChanged,
    required this.onDelete,
    this.isEdited = false,
  });

  @override
  State<IngredientCard> createState() => _IngredientCardState();
}

class _IngredientCardState extends State<IngredientCard> with UnitFields {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _kcalCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late bool _macrosExpanded;

  // Macros stay in grams per 100 g in every unit system.
  String _fmt(double? v) => v == null ? '' : units.number(v, decimals: 2);

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.name);
    _weightCtrl = TextEditingController();
    _kcalCtrl = TextEditingController();
    _proteinCtrl = TextEditingController();
    _carbsCtrl = TextEditingController();
    _fatCtrl = TextEditingController();
    _macrosExpanded = widget.item.proteinPer100g != null ||
        widget.item.carbsPer100g != null ||
        widget.item.fatPer100g != null;
  }

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) {
    final item = widget.item;
    _weightCtrl.text = units.weightValue(item.weightG);
    _kcalCtrl.text = units.densityValue(item.kcalPer100g);
    if (first) {
      _proteinCtrl.text = _fmt(item.proteinPer100g);
      _carbsCtrl.text = _fmt(item.carbsPer100g);
      _fatCtrl.text = _fmt(item.fatPer100g);
    }
  }

  @override
  void didUpdateWidget(IngredientCard old) {
    super.didUpdateWidget(old);
    final n = widget.item;
    // Only overwrite a field whose text doesn't already express the new value.
    // Otherwise our own onChanged would come back here mid-typing, turn "12.5"
    // into "13" and move the cursor.
    if (_nameCtrl.text != n.name) _nameCtrl.text = n.name;
    final p = units.parser;
    _sync(_weightCtrl, old.item.weightG, n.weightG, units.weightValue, p.weight);
    _sync(_kcalCtrl, old.item.kcalPer100g, n.kcalPer100g, units.densityValue,
        p.energyDensity);
    _sync(_proteinCtrl, old.item.proteinPer100g, n.proteinPer100g, _fmt,
        UnitParser.number);
    _sync(_carbsCtrl, old.item.carbsPer100g, n.carbsPer100g, _fmt,
        UnitParser.number);
    _sync(_fatCtrl, old.item.fatPer100g, n.fatPer100g, _fmt, UnitParser.number);
  }

  /// Rewrites [ctrl] only when its text doesn't already show [now] (compared
  /// as formatted text, so unit rounding doesn't count as a change).
  static void _sync(TextEditingController ctrl, double? before, double? now,
      String Function(double) format, double? Function(String) parse) {
    if (now == before) return;
    final typed = parse(ctrl.text);
    final shown = typed == null ? null : format(typed);
    final wanted = now == null ? '' : format(now);
    if (shown != wanted) ctrl.text = wanted;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _weightCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  MealItem get _current => widget.item;

  // Rebuilds the item from the macro controllers. Built explicitly (not via
  // copyWith) so a cleared field becomes null ("unknown") rather than sticking.
  void _emitMacros() {
    widget.onChanged(MealItem(
      id: _current.id,
      mealId: _current.mealId,
      name: _current.name,
      weightG: _current.weightG,
      kcalPer100g: _current.kcalPer100g,
      totalKcal: _current.totalKcal,
      sortOrder: _current.sortOrder,
      nutritionSource: _current.nutritionSource,
      proteinPer100g: UnitParser.number(_proteinCtrl.text),
      carbsPer100g: UnitParser.number(_carbsCtrl.text),
      fatPer100g: UnitParser.number(_fatCtrl.text),
    ));
  }

  void _onNameChanged(String v) =>
      widget.onChanged(_current.copyWith(name: v));

  void _onWeightChanged(String v) {
    final w = units.parser.weight(v) ?? _current.weightG;
    widget.onChanged(_current.copyWith(weightG: w, totalKcal: w / 100 * _current.kcalPer100g));
  }

  void _onKcalChanged(String v) {
    final k = units.parser.energyDensity(v) ?? _current.kcalPer100g;
    widget.onChanged(
      _current.copyWith(
        kcalPer100g: k,
        totalKcal: _current.weightG / 100 * k,
        nutritionSource: null,
      ),
    );
  }

  /// One +/- tap: 10 g, or ½ oz in imperial.
  void _stepWeight(int direction) {
    final step = units.weightStep(grams: 10, ounces: 0.5);
    final newWeight =
        (_current.weightG + direction * step).clamp(0, 9999).toDouble();
    _weightCtrl.text = units.weightValue(newWeight);
    widget.onChanged(
        _current.copyWith(weightG: newWeight, totalKcal: newWeight / 100 * _current.kcalPer100g));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final totalKcal = _current.computedKcal;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    onChanged: _onNameChanged,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                    decoration: InputDecoration(
                      labelText: l.ingredientNameLabel,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (widget.isEdited)
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.edit, size: 10, color: AppColors.accent),
                        const SizedBox(width: 2),
                        Text(l.ingredientEdited,
                            style: const TextStyle(fontSize: 10, color: AppColors.accent)),
                      ],
                    ),
                  ),
                if (!_current.referenceMatched && !widget.isEdited)
                  Tooltip(
                    message: l.ingredientAiValueTooltip,
                    child: const Icon(Icons.science_outlined, size: 16, color: AppColors.subtle),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  onPressed: widget.onDelete,
                  tooltip: l.ingredientRemove,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const Divider(height: 12),
            Row(
              children: [
                Expanded(
                  child: _LabeledField(
                    label: l.ingredientWeight(units.weightUnit),
                    controller: _weightCtrl,
                    onChanged: _onWeightChanged,
                    suffix: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StepButton(icon: Icons.remove, onTap: () => _stepWeight(-1)),
                        _StepButton(icon: Icons.add, onTap: () => _stepWeight(1)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LabeledField(
                    label: l.ingredientKcalPer100g(units.densityUnit),
                    controller: _kcalCtrl,
                    onChanged: _onKcalChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Macros (per 100g) — collapsible, optional
            InkWell(
              onTap: () => setState(() => _macrosExpanded = !_macrosExpanded),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      _macrosExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      size: 18,
                      color: AppColors.subtle,
                    ),
                    const SizedBox(width: 2),
                    Text(l.ingredientMacros,
                        style: const TextStyle(fontSize: 12, color: AppColors.subtle)),
                  ],
                ),
              ),
            ),
            if (_macrosExpanded)
              Row(children: [
                Expanded(
                  child: _LabeledField(
                    label: l.ingredientProtein,
                    controller: _proteinCtrl,
                    onChanged: (_) => _emitMacros(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LabeledField(
                    label: l.ingredientCarbs,
                    controller: _carbsCtrl,
                    onChanged: (_) => _emitMacros(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LabeledField(
                    label: l.ingredientFat,
                    controller: _fatCtrl,
                    onChanged: (_) => _emitMacros(),
                  ),
                ),
              ]),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                units.energy(totalKcal),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final Widget? suffix;

  const _LabeledField({
    required this.label,
    required this.controller,
    required this.onChanged,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.subtle)),
        const SizedBox(height: 2),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [DecimalInputFormatter()],
          decoration: InputDecoration(suffixIcon: suffix),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return IconButton(
      icon: Icon(icon, size: 18, color: AppColors.primary),
      onPressed: onTap,
      tooltip: icon == Icons.add ? l.ingredientIncrease : l.ingredientDecrease,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
    );
  }
}
