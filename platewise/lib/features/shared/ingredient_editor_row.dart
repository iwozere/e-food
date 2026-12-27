import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/units/kitchen_measures.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import 'kitchen_measure_text.dart';

/// The editable part of an ingredient, shared by cooked-dish and recipe
/// editors. Each editor converts its own row type to and from this.
class IngredientValues {
  final String name;
  final double weightG;
  final double kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;

  /// manual | off | swiss_fcd | usda | bls | ai_estimate (drives the badge only).
  final String source;

  /// Kitchen measure the amount is typed in (CR-08-C), or null for weight.
  /// [weightG] stays the source of truth once [gramsPerUnit] is known; while
  /// it isn't, the measure is unresolved and the editor must not save.
  final KitchenUnit? displayUnit;
  final double? displayAmount;
  final double? gramsPerUnit;

  const IngredientValues({
    required this.name,
    required this.weightG,
    required this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.source = 'manual',
    this.displayUnit,
    this.displayAmount,
    this.gramsPerUnit,
  });

  /// A kitchen unit is chosen but its weight or amount is still missing.
  bool get measureUnresolved =>
      displayUnit != null && (gramsPerUnit == null || displayAmount == null);

  double get totalKcal => weightG / 100 * kcalPer100g;
}

/// Card editing one ingredient: name, grams, kcal/100 g, optional macros.
///
/// [note] shows extra context under the name (e.g. the imported source line);
/// a row whose calories are an AI estimate is highlighted until edited.
class IngredientEditorRow extends StatefulWidget {
  final IngredientValues value;
  final ValueChanged<IngredientValues> onChanged;
  final VoidCallback onDelete;
  final String? note;
  final Widget? extraAction;

  /// When given, the amount can also be typed in kitchen measures (pcs, tbsp
  /// …), resolved through this table (CR-08-C). Recipes and the fridge pass
  /// it while the setting is on; cooked dishes are always weighed.
  final KitchenMeasuresTable? measures;

  const IngredientEditorRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onDelete,
    this.note,
    this.extraAction,
    this.measures,
  });

  @override
  State<IngredientEditorRow> createState() => _IngredientEditorRowState();
}

class _IngredientEditorRowState extends State<IngredientEditorRow>
    with UnitFields {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _kcalCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  final _gpuCtrl = TextEditingController();
  late bool _macrosExpanded;

  @override
  void initState() {
    super.initState();
    final v = widget.value;
    _nameCtrl = TextEditingController(text: v.name);
    _weightCtrl = TextEditingController();
    _kcalCtrl = TextEditingController();
    _proteinCtrl = TextEditingController();
    _carbsCtrl = TextEditingController();
    _fatCtrl = TextEditingController();
    // Auto-expand when any macro is already known (e.g. after a barcode scan).
    _macrosExpanded =
        v.proteinPer100g != null ||
        v.carbsPer100g != null ||
        v.fatPer100g != null;
  }

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) {
    final v = widget.value;
    _weightCtrl.text = _amountText(units);
    _gpuCtrl.text = v.gramsPerUnit == null
        ? ''
        : units.weightValue(v.gramsPerUnit!);
    _kcalCtrl.text = units.densityValue(v.kcalPer100g);
    if (first) {
      // Macros stay in grams per 100 g in every unit system.
      String macro(double? g) => g == null ? '' : units.number(g, decimals: 2);
      _proteinCtrl.text = macro(v.proteinPer100g);
      _carbsCtrl.text = macro(v.carbsPer100g);
      _fatCtrl.text = macro(v.fatPer100g);
    }
  }

  @override
  void didUpdateWidget(IngredientEditorRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Measures switched on (or the table finished loading) or off: the
    // amount field changes meaning.
    if ((oldWidget.measures == null) != (widget.measures == null)) {
      _weightCtrl.text = _amountText(units);
    }
    // Scaling changes the weight from outside; keep the field in step.
    final typed = units.parser.weight(_weightCtrl.text);
    if (!_measureMode &&
        oldWidget.value.weightG != widget.value.weightG &&
        (typed == null ||
            units.weightValue(typed) !=
                units.weightValue(widget.value.weightG))) {
      _weightCtrl.text = units.weightValue(widget.value.weightG);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _weightCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    _gpuCtrl.dispose();
    super.dispose();
  }

  IngredientValues get _cur => widget.value;

  /// The amount is typed in a kitchen measure rather than by weight. With the
  /// setting off, a stored measure is shown as weight and cleared on edit.
  bool get _measureMode => widget.measures != null && _cur.displayUnit != null;

  String _amountText(UnitFormatter units) {
    final v = widget.value;
    if (!_measureMode) return units.weightValue(v.weightG);
    final a = v.displayAmount;
    return a == null ? '' : units.number(a, decimals: 2);
  }

  static const _keep = Object();

  // Rebuilt explicitly (not via copyWith) so a cleared macro field becomes
  // null ("unknown") rather than sticking to the previous value.
  IngredientValues _with({
    String? name,
    double? weightG,
    double? kcalPer100g,
    String? source,
    Object? displayUnit = _keep,
    Object? displayAmount = _keep,
    Object? gramsPerUnit = _keep,
  }) => IngredientValues(
    name: name ?? _cur.name,
    weightG: weightG ?? _cur.weightG,
    kcalPer100g: kcalPer100g ?? _cur.kcalPer100g,
    proteinPer100g: UnitParser.number(_proteinCtrl.text),
    carbsPer100g: UnitParser.number(_carbsCtrl.text),
    fatPer100g: UnitParser.number(_fatCtrl.text),
    source: source ?? _cur.source,
    displayUnit: identical(displayUnit, _keep)
        ? _cur.displayUnit
        : displayUnit as KitchenUnit?,
    displayAmount: identical(displayAmount, _keep)
        ? _cur.displayAmount
        : displayAmount as double?,
    gramsPerUnit: identical(gramsPerUnit, _keep)
        ? _cur.gramsPerUnit
        : gramsPerUnit as double?,
  );

  /// Grams for [amount] measures of [gpu] g, or null while either is missing.
  static double? _grams(double? amount, double? gpu) =>
      amount == null || gpu == null ? null : amount * gpu;

  void _onAmountChanged(String v) {
    if (!_measureMode) {
      // Typing a weight clears any measure: amounts show in weight again.
      widget.onChanged(
        _with(
          weightG: units.parser.weight(v) ?? _cur.weightG,
          displayUnit: null,
          displayAmount: null,
          gramsPerUnit: null,
        ),
      );
      return;
    }
    final amount = UnitParser.number(v);
    widget.onChanged(
      _with(displayAmount: amount, weightG: _grams(amount, _cur.gramsPerUnit)),
    );
  }

  void _onGramsPerUnitChanged(String v) {
    final gpu = units.parser.weight(v);
    widget.onChanged(
      _with(
        gramsPerUnit: gpu != null && gpu > 0 ? gpu : null,
        weightG: _grams(_cur.displayAmount, gpu),
      ),
    );
  }

  /// Resolution order (CR-08-C.2): this ingredient's own value for the same
  /// unit, then the bundled table; otherwise the user is asked.
  void _onUnitChanged(KitchenUnit? unit) {
    if (unit == _cur.displayUnit) return;
    if (unit == null) {
      final next = _with(
        displayUnit: null,
        displayAmount: null,
        gramsPerUnit: null,
      );
      widget.onChanged(next);
      _weightCtrl.text = units.weightValue(next.weightG);
      return;
    }
    final gpu = widget.measures!.gramsPerUnit(
      unit,
      _cur.name,
      locale: units.locale,
    );
    // The weight stays as it was: 100 g of eggs becomes 2 pcs, not a guess.
    final amount = gpu != null && _cur.weightG > 0 ? _cur.weightG / gpu : null;
    widget.onChanged(
      _with(displayUnit: unit, displayAmount: amount, gramsPerUnit: gpu),
    );
    _weightCtrl.text = amount == null ? '' : units.number(amount, decimals: 2);
    _gpuCtrl.text = gpu == null ? '' : units.weightValue(gpu);
  }

  void _onNameChanged(String name) {
    // A measure still missing its weight may be known under the new name.
    final unit = _cur.displayUnit;
    if (_measureMode && unit != null && _cur.gramsPerUnit == null) {
      final gpu = widget.measures!.gramsPerUnit(
        unit,
        name,
        locale: units.locale,
      );
      if (gpu != null) {
        _gpuCtrl.text = units.weightValue(gpu);
        widget.onChanged(
          _with(
            name: name,
            gramsPerUnit: gpu,
            weightG: _grams(_cur.displayAmount, gpu),
          ),
        );
        return;
      }
    }
    widget.onChanged(_with(name: name));
  }

  /// "1 tbsp ≈ [15] g   ≈ 30 g", or the question when the table had no
  /// answer: unresolved measures block saving.
  Widget _measureLine(AppLocalizations l) {
    final unit = kitchenUnitLabel(l, _cur.displayUnit!);
    final missing = _cur.gramsPerUnit == null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l.measureOneUnit(unit),
                style: const TextStyle(fontSize: 12, color: AppColors.subtle),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 88,
                child: TextField(
                  key: const ValueKey('gramsPerUnit'),
                  controller: _gpuCtrl,
                  onChanged: _onGramsPerUnitChanged,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: const [DecimalInputFormatter()],
                  decoration: InputDecoration(
                    isDense: true,
                    suffixText: units.weightUnit,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!missing && _cur.displayAmount != null)
                Expanded(
                  child: Text(
                    l.measureTotal(units.weight(_cur.weightG)),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.subtle,
                    ),
                  ),
                ),
            ],
          ),
          if (missing)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l.measureNeedsWeight(unit),
                style: const TextStyle(fontSize: 12, color: AppColors.warning),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final badge = switch (_cur.source) {
      'off' => 'OFF',
      'swiss_fcd' => 'SFCD',
      'usda' => 'USDA',
      'bls' => 'BLS',
      'ai_estimate' => l.ingredientEstimatedBadge,
      _ => '',
    };
    final estimate = _cur.source == 'ai_estimate';
    final badgeColor = estimate ? AppColors.warning : AppColors.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: estimate
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: AppColors.warning.withValues(alpha: 0.6)),
            )
          : null,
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
                    decoration: InputDecoration(
                      labelText: l.editorIngredientLabel,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    onChanged: _onNameChanged,
                  ),
                ),
                if (badge.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: TextStyle(fontSize: 10, color: badgeColor),
                    ),
                  ),
                ?widget.extraAction,
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  onPressed: widget.onDelete,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            if (widget.note != null && widget.note!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  widget.note!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.subtle,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            const Divider(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Field(
                    label: _measureMode
                        ? l.measureAmount
                        : l.ingredientWeight(units.weightUnit),
                    controller: _weightCtrl,
                    onChanged: _onAmountChanged,
                  ),
                ),
                if (widget.measures != null) ...[
                  const SizedBox(width: 8),
                  KitchenUnitPicker(
                    value: _measureMode ? _cur.displayUnit : null,
                    weightUnit: units.weightUnit,
                    onChanged: _onUnitChanged,
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: _Field(
                    label: l.ingredientKcalPer100g(units.densityUnit),
                    controller: _kcalCtrl,
                    // A value typed by the user is no longer an AI estimate.
                    onChanged: (v) => widget.onChanged(
                      _with(
                        kcalPer100g:
                            units.parser.energyDensity(v) ?? _cur.kcalPer100g,
                        source: estimate ? 'manual' : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_measureMode) _measureLine(l),
            const SizedBox(height: 8),
            // Macros (per 100 g): collapsible, optional.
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
                    Text(
                      l.ingredientMacros,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.subtle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_macrosExpanded)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: _Field(
                        label: l.ingredientProtein,
                        controller: _proteinCtrl,
                        onChanged: (_) => widget.onChanged(_with()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Field(
                        label: l.ingredientCarbs,
                        controller: _carbsCtrl,
                        onChanged: (_) => widget.onChanged(_with()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Field(
                        label: l.ingredientFat,
                        controller: _fatCtrl,
                        onChanged: (_) => widget.onChanged(_with()),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                units.energy(_cur.totalKcal),
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const _Field({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.subtle),
        ),
        const SizedBox(height: 2),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [DecimalInputFormatter()],
        ),
      ],
    );
  }
}

/// Weight (g or oz) or a kitchen unit, with the same label-above layout as
/// the fields beside it.
class KitchenUnitPicker extends StatelessWidget {
  final KitchenUnit? value;
  final String weightUnit;
  final ValueChanged<KitchenUnit?> onChanged;

  const KitchenUnitPicker({
    super.key,
    required this.value,
    required this.weightUnit,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      width: 76,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.measureUnit,
            style: const TextStyle(fontSize: 11, color: AppColors.subtle),
          ),
          const SizedBox(height: 2),
          DropdownButton<KitchenUnit?>(
            key: const ValueKey('measureUnit'),
            value: value,
            isExpanded: true,
            onChanged: onChanged,
            items: [
              DropdownMenuItem(value: null, child: Text(weightUnit)),
              for (final u in KitchenUnit.values)
                DropdownMenuItem(value: u, child: Text(kitchenUnitLabel(l, u))),
            ],
          ),
        ],
      ),
    );
  }
}
