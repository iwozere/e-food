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
import '../../models/meal_item.dart';
import '../../widgets/meal_type_selector.dart';

class _Item {
  String name;
  double weightG;
  double kcalPer100g;
  final String? barcode;
  final String? imageUrl;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;

  _Item({
    required this.name,
    required this.weightG,
    required this.kcalPer100g,
    this.barcode,
    this.imageUrl,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
  });

  double get totalKcal => weightG / 100 * kcalPer100g;
}

class BarcodeMealBuilderScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? initialItem;
  const BarcodeMealBuilderScreen({super.key, this.initialItem});

  @override
  ConsumerState<BarcodeMealBuilderScreen> createState() =>
      _BarcodeMealBuilderScreenState();
}

class _BarcodeMealBuilderScreenState
    extends ConsumerState<BarcodeMealBuilderScreen> {
  late final List<_Item> _items;
  final _notesCtrl = TextEditingController();
  MealType? _mealType;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _mealType = Meal.detectTypeFromTime();
    final init = widget.initialItem;
    _items = init != null
        ? [
            _Item(
              name: init['name'] as String? ?? '',
              weightG: (init['weightG'] as double?) ?? 100.0,
              kcalPer100g: (init['kcalPer100g'] as double?) ?? 0.0,
              barcode: init['barcode'] as String?,
              imageUrl: init['imageUrl'] as String?,
              proteinPer100g: init['proteinPer100g'] as double?,
              carbsPer100g: init['carbsPer100g'] as double?,
              fatPer100g: init['fatPer100g'] as double?,
            ),
          ]
        : [];
    final mt = init?['mealType'];
    if (mt is MealType) {
      _mealType = mt;
    } else if (mt is String) {
      _mealType = MealType.tryParse(mt) ?? _mealType;
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _totalKcal => _items.fold(0.0, (s, i) => s + i.totalKcal);

  Future<void> _scanItem() async {
    final result = await context.push<Map<String, dynamic>?>(
      '/scan',
      extra: {'pickMode': true},
    );
    if (result != null && mounted) {
      setState(() {
        _items.add(_Item(
          name: result['name'] as String? ?? '',
          weightG: (result['weightG'] as double?) ?? 100.0,
          kcalPer100g: (result['kcalPer100g'] as double?) ?? 0.0,
          barcode: result['barcode'] as String?,
          imageUrl: result['imageUrl'] as String?,
          proteinPer100g: result['proteinPer100g'] as double?,
          carbsPer100g: result['carbsPer100g'] as double?,
          fatPer100g: result['fatPer100g'] as double?,
        ));
      });
    }
  }

  Future<void> _addManually() async {
    final result = await showModalBottomSheet<_Item>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ManualItemSheet(),
    );
    if (result != null && mounted) {
      setState(() => _items.add(result));
    }
  }

  Future<void> _logMeal() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).builderAddItemFirst)),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final names = _items.take(2).map((i) => i.name).join(', ');
      final mealName = _items.length > 2 ? '$names…' : names;

      String photoPath = '';
      final firstImageUrl = _items.firstWhere(
        (i) => i.imageUrl != null,
        orElse: () => _items.first,
      ).imageUrl;
      if (firstImageUrl != null) {
        final imgSvc = ref.read(imageServiceProvider);
        final filename =
            'barcode_multi_${DateTime.now().millisecondsSinceEpoch}.jpg';
        photoPath = await imgSvc.downloadAndSave(firstImageUrl, filename: filename) ?? '';
      }

      final meal = Meal(
        createdAt: DateTime.now(),
        photoPath: photoPath,
        name: mealName,
        totalKcal: _totalKcal,
        utensil: Utensil.fork,
        modelUsed: 'barcode',
        mealType: _mealType,
        source: MealSource.barcode,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        items: _items
            .map((i) => MealItem(
                  name: i.name,
                  weightG: i.weightG,
                  kcalPer100g: i.kcalPer100g,
                  totalKcal: i.totalKcal,
                  proteinPer100g: i.proteinPer100g,
                  carbsPer100g: i.carbsPer100g,
                  fatPer100g: i.fatPer100g,
                ))
            .toList(),
      );
      await ref.read(mealsRepositoryProvider).insertMeal(meal);
      if (!mounted) return;
      context.go('/history');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.builderTitle),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ..._items.asMap().entries.map(
                      (e) => _ItemCard(
                        item: e.value,
                        onAmountChanged: (v) =>
                            setState(() => e.value.weightG = v),
                        onDelete: () =>
                            setState(() => _items.removeAt(e.key)),
                      ),
                    ),
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        l.builderEmpty,
                        style: const TextStyle(color: AppColors.subtle),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _scanItem,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: Text(l.captureScanBarcode),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _addManually,
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l.builderAddManually),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                MealTypeSelector(
                  value: _mealType,
                  onChanged: (t) => setState(() => _mealType = t),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: l.resultsNotesLabel,
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
          ),
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l.builderItemCount(_items.length),
                        style:
                            const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        l.builderTotalKcal(context.units.energy(_totalKcal)),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      // The theme's full-width minimum cannot be laid out in a Row.
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _saving ? null : _logMeal,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(l.logPortionLogMeal),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Item card ─────────────────────────────────────────────────────────────────

class _ItemCard extends StatefulWidget {
  final _Item item;
  final ValueChanged<double> onAmountChanged;
  final VoidCallback onDelete;

  const _ItemCard({
    required this.item,
    required this.onAmountChanged,
    required this.onDelete,
  });

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> with UnitFields {
  final _ctrl = TextEditingController();

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) =>
      _ctrl.text = units.weightValue(widget.item.weightG);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// One +/- tap: 10 g, or ½ oz in imperial.
  void _step(int direction) {
    final step = units.weightStep(grams: 10, ounces: 0.5);
    final v =
        (widget.item.weightG + direction * step).clamp(1, 9999).toDouble();
    _ctrl.text = units.weightValue(v);
    widget.onAmountChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _step(-1),
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        color: AppColors.primary,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 72,
                        child: TextField(
                          controller: _ctrl,
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: const [DecimalInputFormatter()],
                          decoration: InputDecoration(
                            suffixText: units.weightUnit,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 6),
                          ),
                          onChanged: (v) {
                            final val = units.parser.weight(v);
                            if (val != null && val > 0) {
                              widget.onAmountChanged(val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () => _step(1),
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        color: AppColors.primary,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const Spacer(),
                      Text(
                        units.energy(widget.item.totalKcal),
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: widget.onDelete,
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Manual item entry sheet ───────────────────────────────────────────────────

class _ManualItemSheet extends StatefulWidget {
  const _ManualItemSheet();

  @override
  State<_ManualItemSheet> createState() => _ManualItemSheetState();
}

class _ManualItemSheetState extends State<_ManualItemSheet> with UnitFields {
  final _nameCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  double _amount = 100;

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) =>
      _amountCtrl.text = units.weightValue(_amount);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  /// One +/- tap: 10 g, or ½ oz in imperial.
  void _step(int direction) {
    final step = units.weightStep(grams: 10, ounces: 0.5);
    final v = (_amount + direction * step).clamp(1, 9999).toDouble();
    setState(() {
      _amount = v;
      _amountCtrl.text = units.weightValue(v);
    });
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).barcodeNameRequired)));
      return;
    }
    final kcal = units.parser.energyDensity(_kcalCtrl.text) ?? 0;
    Navigator.pop(
      context,
      _Item(name: name, weightG: _amount, kcalPer100g: kcal),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            decoration: InputDecoration(labelText: l.barcodeProductNameStar),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _kcalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [DecimalInputFormatter()],
                  decoration: InputDecoration(
                    labelText: l.ingredientKcalPer100g(units.densityUnit),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                onPressed: () => _step(-1),
                icon: const Icon(Icons.remove_circle_outline),
                color: AppColors.primary,
              ),
              SizedBox(
                width: 72,
                child: TextField(
                  controller: _amountCtrl,
                  textAlign: TextAlign.center,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [DecimalInputFormatter()],
                  decoration: InputDecoration(suffixText: units.weightUnit),
                  onChanged: (v) =>
                      setState(() => _amount = units.parser.weight(v) ?? _amount),
                ),
              ),
              IconButton(
                onPressed: () => _step(1),
                icon: const Icon(Icons.add_circle_outline),
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _nameCtrl.text.trim().isEmpty ? null : _submit,
              icon: const Icon(Icons.add),
              label: Text(l.resultsAddItem),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Meal type chips ───────────────────────────────────────────────────────────

