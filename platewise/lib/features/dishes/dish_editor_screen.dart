import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/cooked_dish.dart';
import '../../models/dish_item.dart';
import '../fridge/pantry_deduct_sheet.dart';
import '../shared/ingredient_editor_row.dart';
import '../shared/ingredient_picker_sheet.dart';
import '../shared/photo_picker_field.dart';

class DishEditorScreen extends ConsumerStatefulWidget {
  final CookedDish? existing;
  // When opened from BarcodeResultScreen: pre-populate one ingredient
  final Map<String, dynamic>? prefill;

  /// "Cook this": the recipe, already scaled to the servings being cooked.
  final CookbookRecipe? fromRecipe;

  const DishEditorScreen(
      {super.key, this.existing, this.prefill, this.fromRecipe});

  @override
  ConsumerState<DishEditorScreen> createState() => _DishEditorScreenState();
}

class _DishEditorScreenState extends ConsumerState<DishEditorScreen>
    with UnitFields {
  final _nameCtrl = TextEditingController();
  final _yieldCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String? _photoPath;
  late List<DishItem> _items;
  // Keys keep each row's text controllers with its item when rows are removed.
  late List<UniqueKey> _keys;
  String? _yieldError;
  bool _saving = false;
  double _multiplier = 1.0;

  /// Cooked weight in grams; the field shows it in the user's units.
  double _yield = 0;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final r = widget.fromRecipe;
    _nameCtrl.text = e?.name ?? r?.name ?? '';
    _yield = e?.yieldG ?? 0;
    _notesCtrl.text = e?.notes ?? '';
    _photoPath = e?.photoPath ?? r?.photoPath;
    _items = e?.items.map((i) => i.copyWith(id: null, dishId: null)).toList() ??
        r?.toDishItems() ??
        [];

    // Pre-fill from barcode result if provided
    final pf = widget.prefill;
    if (pf != null) {
      _items.add(DishItem(
        name: pf['prefillName'] as String? ?? '',
        weightG: (pf['prefillAmount'] as double?) ?? 100.0,
        kcalPer100g: (pf['prefillKcal'] as double?) ?? 0.0,
        totalKcal: ((pf['prefillAmount'] as double?) ?? 100.0) /
            100 *
            ((pf['prefillKcal'] as double?) ?? 0.0),
        source: 'off',
        barcode: pf['prefillBarcode'] as String?,
        proteinPer100g: pf['prefillProtein'] as double?,
        carbsPer100g: pf['prefillCarbs'] as double?,
        fatPer100g: pf['prefillFat'] as double?,
      ));
    }
    _keys = [for (final _ in _items) UniqueKey()];
  }

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) {
    _yieldCtrl.text = _yield > 0 ? units.weightValue(_yield) : '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _yieldCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _yieldG => _yield;
  double get _sumKcal => _items.fold(0.0, (s, i) => s + i.totalKcal);
  double get _rawGrams => _items.fold(0.0, (s, i) => s + i.weightG);
  double get _kcalPer100g => CookedDish.computeKcalPer100g(_items, _yieldG);

  /// Expected cooked weight from earlier cooks of the same recipe, shown as a
  /// hint only: the user should still weigh the dish.
  double? get _expectedYieldG {
    final ratio = widget.fromRecipe?.learnedYieldRatio;
    return ratio == null || _rawGrams <= 0 ? null : ratio * _rawGrams;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final dest = await pickAndSavePhoto(context, ref, source);
    if (dest != null && mounted) setState(() => _photoPath = dest);
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.editorNameRequired)));
      return;
    }
    if (_yieldG <= 0) {
      setState(() => _yieldError = l.editorYieldError);
      return;
    }
    setState(() { _yieldError = null; _saving = true; });
    try {
      final now = DateTime.now();
      final kcal100 = CookedDish.computeKcalPer100g(_items, _yieldG);
      final repo = ref.read(dishesRepositoryProvider);
      final notes = _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim();
      if (widget.existing == null) {
        final recipe = widget.fromRecipe;
        final dish = CookedDish(
          name: name,
          yieldG: _yieldG,
          kcalPer100g: kcal100,
          photoPath: _photoPath,
          notes: notes,
          createdAt: now,
          updatedAt: now,
          items: _items,
          templateId: recipe?.id,
          cookedAt: recipe == null ? null : now,
        );
        final id = await repo.insertDish(dish);
        if (recipe?.id != null && _rawGrams > 0) {
          await ref
              .read(cookbookRepositoryProvider)
              .recordCook(recipe!.id!, yieldRatio: _yieldG / _rawGrams);
        }
        if (!mounted) return;
        if (recipe != null) {
          // Take what was used out of the fridge (CR-07-D), then straight on
          // to logging the first portion of what was just cooked.
          await offerPantryDeduction(context, ref, _items);
          if (!mounted) return;
          context.pushReplacement('/dishes/$id', extra: {'logNow': true});
          return;
        }
      } else {
        final updated = widget.existing!.copyWith(
          name: name,
          yieldG: _yieldG,
          kcalPer100g: kcal100,
          photoPath: _photoPath,
          notes: notes,
          updatedAt: now,
          items: _items,
        );
        await repo.updateDish(updated);
      }
      if (!mounted) return;
      context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _applyMultiplier(double target) {
    if (target == _multiplier) return;
    final ratio = target / _multiplier;
    setState(() {
      _yield *= ratio;
      _multiplier = target;
      _items = _items
          .map((i) => i.copyWith(
                weightG: i.weightG * ratio,
                totalKcal: i.totalKcal * ratio,
              ))
          .toList();
      _yieldCtrl.text = units.weightValue(_yield);
    });
  }

  Future<void> _addIngredient() async {
    final picked = await showIngredientPicker(context);
    if (picked == null || !mounted) return;
    final w = picked.weightG ?? 100.0;
    setState(() {
      _items.add(DishItem(
        name: picked.name,
        weightG: w,
        kcalPer100g: picked.kcalPer100g,
        totalKcal: w / 100 * picked.kcalPer100g,
        source: picked.source,
        barcode: picked.barcode,
        proteinPer100g: picked.proteinPer100g,
        carbsPer100g: picked.carbsPer100g,
        fatPer100g: picked.fatPer100g,
      ));
      _keys.add(UniqueKey());
    });
  }

  static IngredientValues _toValues(DishItem i) => IngredientValues(
        name: i.name,
        weightG: i.weightG,
        kcalPer100g: i.kcalPer100g,
        proteinPer100g: i.proteinPer100g,
        carbsPer100g: i.carbsPer100g,
        fatPer100g: i.fatPer100g,
        source: i.source,
      );

  static DishItem _fromValues(DishItem old, IngredientValues v) => DishItem(
        id: old.id,
        dishId: old.dishId,
        name: v.name,
        weightG: v.weightG,
        kcalPer100g: v.kcalPer100g,
        totalKcal: v.totalKcal,
        source: v.source,
        barcode: old.barcode,
        sortOrder: old.sortOrder,
        proteinPer100g: v.proteinPer100g,
        carbsPer100g: v.carbsPer100g,
        fatPer100g: v.fatPer100g,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isNew = widget.existing == null;
    final expected = _expectedYieldG;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fromRecipe != null
            ? l.cookThisTitle
            : isNew
                ? l.dishesNew
                : l.mealDetailEditDish),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (widget.fromRecipe case final r? when r.steps.isNotEmpty)
            IconButton(
              tooltip: l.cookModeTooltip,
              icon: const Icon(Icons.play_arrow_outlined),
              onPressed: () => context.push('/cookbook/${r.id}/cook',
                  extra: {'recipe': r, 'fromDishEditor': true}),
            ),
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Text(l.actionSave,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.fromRecipe != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(l.cookThisHint,
                        style: const TextStyle(color: AppColors.subtle)),
                  ),
                // Photo
                PhotoPickerField(path: _photoPath, onPick: _pickPhoto),
                const SizedBox(height: 16),
                // Name
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(labelText: l.editorDishName),
                ),
                const SizedBox(height: 12),
                // Yield
                TextField(
                  controller: _yieldCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [DecimalInputFormatter()],
                  decoration: InputDecoration(
                    labelText: l.editorYieldLabel(units.weightUnit),
                    hintText: expected != null
                        ? l.cookThisExpectedYield(units.weight(expected))
                        : l.editorYieldHint,
                    suffixText: units.weightUnit,
                    errorText: _yieldError,
                  ),
                  onChanged: (v) =>
                      setState(() => _yield = units.parser.weight(v) ?? 0),
                ),
                const SizedBox(height: 12),
                // Notes
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: l.resultsNotesLabel),
                ),
                const SizedBox(height: 16),
                // Scale multiplier chips; wraps onto a second line on
                // narrow screens instead of overflowing.
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 4,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        l.editorScale,
                        style: const TextStyle(color: AppColors.subtle, fontSize: 13),
                      ),
                    ),
                    for (final m in [0.5, 1.0, 2.0, 3.0, 4.0])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: ChoiceChip(
                          label: Text(
                            m == 0.5
                                ? '×½'
                                : m == 1.0
                                    ? '×1'
                                    : '×${m.toInt()}',
                          ),
                          selected: _multiplier == m,
                          onSelected: (_) => _applyMultiplier(m),
                          selectedColor:
                              AppColors.primary.withValues(alpha: 0.2),
                          checkmarkColor: AppColors.primary,
                          showCheckmark: false,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                // Ingredient list
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l.mealDetailIngredients,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: _addIngredient,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l.actionAdd),
                    ),
                  ],
                ),
                for (var i = 0; i < _items.length; i++)
                  IngredientEditorRow(
                    key: _keys[i],
                    value: _toValues(_items[i]),
                    onChanged: (v) =>
                        setState(() => _items[i] = _fromValues(_items[i], v)),
                    onDelete: () => setState(() {
                      _items.removeAt(i);
                      _keys.removeAt(i);
                    }),
                  ),
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Text(l.editorNoIngredients,
                          style: const TextStyle(color: AppColors.subtle)),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          // Sticky summary bar
          _SummaryBar(sumKcal: _sumKcal, kcalPer100g: _kcalPer100g, yieldG: _yieldG),
        ],
      ),
    );
  }
}

// ── Summary bar ───────────────────────────────────────────────────────────────

class _SummaryBar extends StatelessWidget {
  final double sumKcal;
  final double kcalPer100g;
  final double yieldG;
  const _SummaryBar(
      {required this.sumKcal,
      required this.kcalPer100g,
      required this.yieldG});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final units = context.units;
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              l.editorTotalKcal(units.energy(sumKcal)),
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              yieldG > 0
                  ? l.editorPer100(units.densityBasis,
                      '${units.densityValue(kcalPer100g)} ${units.energyUnit}')
                  : l.editorPer100Unknown(units.densityBasis, units.energyUnit),
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
