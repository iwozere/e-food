import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';

/// The editable part of an ingredient, shared by cooked-dish and recipe
/// editors. Each editor converts its own row type to and from this.
class IngredientValues {
  final String name;
  final double weightG;
  final double kcalPer100g;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;

  /// manual | off | swiss_fcd | usda | ai_estimate (drives the badge only).
  final String source;

  const IngredientValues({
    required this.name,
    required this.weightG,
    required this.kcalPer100g,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
    this.source = 'manual',
  });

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

  const IngredientEditorRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onDelete,
    this.note,
    this.extraAction,
  });

  @override
  State<IngredientEditorRow> createState() => _IngredientEditorRowState();
}

class _IngredientEditorRowState extends State<IngredientEditorRow> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _kcalCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;
  late bool _macrosExpanded;

  static String _fmt(double? v) => v == null
      ? ''
      : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString());

  @override
  void initState() {
    super.initState();
    final v = widget.value;
    _nameCtrl = TextEditingController(text: v.name);
    _weightCtrl = TextEditingController(text: v.weightG.toStringAsFixed(0));
    _kcalCtrl = TextEditingController(text: v.kcalPer100g.toStringAsFixed(0));
    _proteinCtrl = TextEditingController(text: _fmt(v.proteinPer100g));
    _carbsCtrl = TextEditingController(text: _fmt(v.carbsPer100g));
    _fatCtrl = TextEditingController(text: _fmt(v.fatPer100g));
    // Auto-expand when any macro is already known (e.g. after a barcode scan).
    _macrosExpanded = v.proteinPer100g != null ||
        v.carbsPer100g != null ||
        v.fatPer100g != null;
  }

  @override
  void didUpdateWidget(IngredientEditorRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Scaling changes the weight from outside; keep the field in step.
    if (oldWidget.value.weightG != widget.value.weightG &&
        double.tryParse(_weightCtrl.text) != widget.value.weightG) {
      _weightCtrl.text = widget.value.weightG.toStringAsFixed(0);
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
    super.dispose();
  }

  IngredientValues get _cur => widget.value;

  // Rebuilt explicitly (not via copyWith) so a cleared macro field becomes
  // null ("unknown") rather than sticking to the previous value.
  IngredientValues _with({
    String? name,
    double? weightG,
    double? kcalPer100g,
    String? source,
  }) =>
      IngredientValues(
        name: name ?? _cur.name,
        weightG: weightG ?? _cur.weightG,
        kcalPer100g: kcalPer100g ?? _cur.kcalPer100g,
        proteinPer100g: double.tryParse(_proteinCtrl.text),
        carbsPer100g: double.tryParse(_carbsCtrl.text),
        fatPer100g: double.tryParse(_fatCtrl.text),
        source: source ?? _cur.source,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final badge = switch (_cur.source) {
      'off' => 'OFF',
      'swiss_fcd' => 'SFCD',
      'usda' => 'USDA',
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
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: l.editorIngredientLabel,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  onChanged: (v) => widget.onChanged(_with(name: v)),
                ),
              ),
              if (badge.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(right: 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(badge,
                      style: TextStyle(fontSize: 10, color: badgeColor)),
                ),
              ?widget.extraAction,
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.error),
                onPressed: widget.onDelete,
                visualDensity: VisualDensity.compact,
              ),
            ]),
            if (widget.note != null && widget.note!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(widget.note!,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.subtle,
                        fontStyle: FontStyle.italic)),
              ),
            const Divider(height: 12),
            Row(children: [
              Expanded(
                child: _Field(
                  label: l.ingredientWeight,
                  controller: _weightCtrl,
                  onChanged: (v) => widget.onChanged(
                      _with(weightG: double.tryParse(v) ?? _cur.weightG)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Field(
                  label: l.ingredientKcalPer100g,
                  controller: _kcalCtrl,
                  // A value typed by the user is no longer an AI estimate.
                  onChanged: (v) => widget.onChanged(_with(
                    kcalPer100g: double.tryParse(v) ?? _cur.kcalPer100g,
                    source: estimate ? 'manual' : null,
                  )),
                ),
              ),
            ]),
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
                    Text(l.ingredientMacros,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.subtle)),
                  ],
                ),
              ),
            ),
            if (_macrosExpanded)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(children: [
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
                ]),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                l.kcalValue(_cur.totalKcal.round()),
                style: const TextStyle(
                    color: AppColors.accent, fontWeight: FontWeight.bold),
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
  const _Field(
      {required this.label, required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.subtle)),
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
