import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/open_food_facts_service.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cached_product.dart';
import '../../models/enums.dart';
import '../../models/meal.dart';
import '../../models/meal_item.dart';
import '../../widgets/meal_type_selector.dart';
import 'add_to_menu.dart';

class BarcodeResultScreen extends ConsumerStatefulWidget {
  final String barcode;
  final bool pickMode;
  const BarcodeResultScreen({super.key, required this.barcode, this.pickMode = false});

  @override
  ConsumerState<BarcodeResultScreen> createState() =>
      _BarcodeResultScreenState();
}

class _BarcodeResultScreenState extends ConsumerState<BarcodeResultScreen>
    with UnitFields {
  CachedProduct? _product;
  bool _loading = true;
  String? _errorMsg;

  // editable fields
  late TextEditingController _nameCtrl;
  late TextEditingController _kcalCtrl;
  late TextEditingController _amountCtrl;
  double _amount = 100;
  MealType? _mealType;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _kcalCtrl = TextEditingController();
    _amountCtrl = TextEditingController();
    _mealType = Meal.detectTypeFromTime();
    _lookup();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final products = ref.read(productsRepositoryProvider);
    final off = ref.read(offServiceProvider);

    // Step 1: local cache
    var product = await products.getByBarcode(widget.barcode);
    if (product == null) {
      // Step 2: Open Food Facts
      try {
        product = await off.lookup(widget.barcode);
        await products.upsert(product);
      } on OffProductNotFoundException {
        if (mounted) setState(() { _loading = false; _errorMsg = 'not_found'; });
        return;
      } on OffServiceException {
        if (mounted) setState(() { _loading = false; _errorMsg = 'service_error'; });
        return;
      } catch (_) {
        if (mounted) setState(() { _loading = false; _errorMsg = 'service_error'; });
        return;
      }
    }

    if (!mounted) return;
    final defaultAmount = product.packSizeG ?? 100.0;
    setState(() {
      _product = product;
      _loading = false;
      _amount = defaultAmount;
      _nameCtrl.text = product!.name;
      _kcalPer100 = product.kcalPer100g;
      fillUnitFields(units, first: false);
    });
  }

  /// kcal per 100 g as typed (the label basis in every unit system); null
  /// while the field doesn't hold a number.
  double? _kcalPer100;

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) {
    _kcalCtrl.text = _kcalPer100 == null ? '' : units.energyValue(_kcalPer100!);
    _amountCtrl.text = units.weightValue(_amount);
  }

  double get _totalKcal {
    final kcal = _kcalPer100 ?? (_product?.kcalPer100g ?? 0);
    return _amount / 100 * kcal;
  }

  /// One +/- tap: 10 g, or ½ oz in imperial.
  void _stepAmount(int direction) {
    final step = units.weightStep(grams: 10, ounces: 0.5);
    final newVal = (_amount + direction * step).clamp(0, 9999).toDouble();
    setState(() {
      _amount = newVal;
      _amountCtrl.text = units.weightValue(newVal);
    });
  }

  Future<void> _logMeal() async {
    final p = _product;
    if (p == null) return;
    final kcalPer100 = _kcalPer100 ?? p.kcalPer100g;
    final total = _amount / 100 * kcalPer100;

    String photoPath = '';
    if (p.imageUrl != null) {
      final imgSvc = ref.read(imageServiceProvider);
      final filename =
          'barcode_${widget.barcode}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      photoPath = await imgSvc.downloadAndSave(p.imageUrl!, filename: filename) ?? '';
    }

    final meal = Meal(
      createdAt: DateTime.now(),
      photoPath: photoPath,
      name: _nameCtrl.text.trim(),
      totalKcal: total,
      utensil: Utensil.fork,
      modelUsed: 'barcode',
      mealType: _mealType,
      source: MealSource.barcode,
      barcode: widget.barcode,
      items: [
        MealItem(
          name: _nameCtrl.text.trim(),
          weightG: _amount,
          kcalPer100g: kcalPer100,
          totalKcal: total,
          proteinPer100g: p.proteinG,
          carbsPer100g: p.carbsG,
          fatPer100g: p.fatG,
        ),
      ],
    );
    await ref.read(mealsRepositoryProvider).insertMeal(meal);
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    context.go('/history');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.barcodeLoggedSnack(_nameCtrl.text, context.units.energy(total)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(l.barcodeTitle(widget.barcode))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMsg != null) {
      return _NotFoundScreen(barcode: widget.barcode, isTimeout: _errorMsg == 'service_error', pickMode: widget.pickMode);
    }

    final p = _product!;

    return Scaffold(
      appBar: AppBar(title: Text(p.brand ?? l.barcodeProductFallback)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Product image
          if (p.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: p.imageUrl!,
                height: 180,
                fit: BoxFit.contain,
                errorWidget: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          const SizedBox(height: 16),
          // Name & brand row
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              labelText: l.barcodeProductName,
              suffix: p.brand != null
                  ? Text(p.brand!,
                      style: const TextStyle(color: AppColors.subtle, fontSize: 13))
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          // Pack size row
          Row(children: [
            Text(
                l.barcodePack(
                    p.packSizeG != null ? '${p.packSizeG!.round()} g/ml' : '—'),
                style: const TextStyle(color: AppColors.subtle)),
          ]),
          const SizedBox(height: 16),
          // Nutrition table
          _NutritionCard(
              product: p,
              kcalCtrl: _kcalCtrl,
              onKcalChanged: (v) =>
                  setState(() => _kcalPer100 = units.parser.energy(v))),
          const SizedBox(height: 16),
          // Amount stepper
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.barcodeHowMuch,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () => _stepAmount(-1),
                        icon: const Icon(Icons.remove_circle_outline),
                        color: AppColors.primary,
                      ),
                      SizedBox(
                        // Fits a 4-digit amount next to "ml/g".
                        width: 130,
                        child: TextField(
                          controller: _amountCtrl,
                          textAlign: TextAlign.center,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: const [DecimalInputFormatter()],
                          decoration: InputDecoration(
                            suffixText: p.packSizeG != null && units.weightUnit == 'g'
                                ? 'ml/g'
                                : units.weightUnit,
                          ),
                          onChanged: (v) {
                            setState(() => _amount = units.parser.weight(v) ?? _amount);
                          },
                        ),
                      ),
                      IconButton(
                        onPressed: () => _stepAmount(1),
                        icon: const Icon(Icons.add_circle_outline),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      l.barcodeTotal(units.energy(_totalKcal)),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Meal type
          MealTypeSelector(
            value: _mealType,
            onChanged: (t) => setState(() => _mealType = t),
          ),
          const SizedBox(height: 24),
          // Actions, stacked full width: side by side, German labels
          // ("Diese Mahlzeit erfassen", "Hinzufügen zu…") wrapped to 3 lines.
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _logMeal,
              icon: const Icon(Icons.check),
              label: Text(l.barcodeLogMeal),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                final kcalPer100 = _kcalPer100 ?? p.kcalPer100g;
                if (widget.pickMode) {
                  context.pop(<String, dynamic>{
                    'name': _nameCtrl.text.trim(),
                    'kcalPer100g': kcalPer100,
                    'weightG': _amount,
                    'barcode': widget.barcode,
                    'imageUrl': p.imageUrl,
                    'proteinPer100g': p.proteinG,
                    'carbsPer100g': p.carbsG,
                    'fatPer100g': p.fatG,
                  });
                } else {
                  showAddToMenu(context, ref, {
                    'prefillName': _nameCtrl.text,
                    'prefillKcal': kcalPer100,
                    'prefillAmount': _amount,
                    'prefillBarcode': widget.barcode,
                    'prefillProtein': p.proteinG,
                    'prefillCarbs': p.carbsG,
                    'prefillFat': p.fatG,
                  });
                }
              },
              icon: const Icon(Icons.menu_book),
              label: Text(widget.pickMode ? l.barcodeAddToDish : l.barcodeAddTo),
            ),
          ),
          if (!widget.pickMode) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  final kcalPer100 = _kcalPer100 ?? p.kcalPer100g;
                  context.push('/barcode-meal-builder', extra: <String, dynamic>{
                    'name': _nameCtrl.text.trim(),
                    'kcalPer100g': kcalPer100,
                    'weightG': _amount,
                    'barcode': widget.barcode,
                    'mealType': _mealType,
                    'imageUrl': p.imageUrl,
                  });
                },
                icon: const Icon(Icons.playlist_add),
                label: Text(l.barcodeAddMoreItems),
              ),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  final CachedProduct product;
  final TextEditingController kcalCtrl;
  final ValueChanged<String> onKcalChanged;

  const _NutritionCard({
    required this.product,
    required this.kcalCtrl,
    required this.onKcalChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final units = context.units;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.barcodeNutritionHeader,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: Text(l.barcodeEnergy(units.energyUnit))),
              SizedBox(
                width: 90,
                child: TextField(
                  controller: kcalCtrl,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(suffixText: units.energyUnit),
                  onChanged: onKcalChanged,
                ),
              ),
            ]),
            if (product.proteinG != null) _Row(l.macroProtein, product.proteinG!, 'g'),
            if (product.carbsG != null) _Row(l.macroCarbs, product.carbsG!, 'g'),
            if (product.fatG != null) _Row(l.macroFat, product.fatG!, 'g'),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final double value;
  final String unit;
  const _Row(this.label, this.value, this.unit);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.subtle))),
        Text('${value.toStringAsFixed(1)} $unit',
            style: const TextStyle(color: AppColors.subtle)),
      ]),
    );
  }
}


class _NotFoundScreen extends ConsumerStatefulWidget {
  final String barcode;
  final bool isTimeout;
  final bool pickMode;
  const _NotFoundScreen({required this.barcode, required this.isTimeout, this.pickMode = false});

  @override
  ConsumerState<_NotFoundScreen> createState() => _NotFoundScreenState();
}

class _NotFoundScreenState extends ConsumerState<_NotFoundScreen>
    with UnitFields {
  bool _showForm = false;

  // manual-entry form state
  final _nameCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  double _amount = 100;

  /// kcal per 100 g as typed; 0 while the field is empty.
  double _kcalPer100 = 0;

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) {
    if (!first) {
      _kcalCtrl.text = _kcalPer100 > 0 ? units.energyValue(_kcalPer100) : '';
    }
    _amountCtrl.text = units.weightValue(_amount);
  }
  MealType _mealType = Meal.detectTypeFromTime();
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _kcalCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  double get _totalKcal {
    return _amount / 100 * _kcalPer100;
  }

  Future<void> _openContribute() async {
    final uri = Uri.parse(
        'https://world.openfoodfacts.org/product/${widget.barcode}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  /// One +/- tap: 10 g, or ½ oz in imperial.
  void _stepAmount(int direction) {
    final step = units.weightStep(grams: 10, ounces: 0.5);
    final v = (_amount + direction * step).clamp(0, 9999).toDouble();
    setState(() {
      _amount = v;
      _amountCtrl.text = units.weightValue(v);
    });
  }

  void _addToDish() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).barcodeNameRequired)),
      );
      return;
    }
    final kcal = _kcalPer100;
    context.pop(<String, dynamic>{
      'name': name,
      'kcalPer100g': kcal,
      'weightG': _amount,
      'barcode': widget.barcode,
    });
  }

  Future<void> _logManual() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.barcodeNameRequired)));
      return;
    }
    final kcal = _kcalPer100;
    final total = _amount / 100 * kcal;
    // Warn (don't block) when logging a 0-kcal entry — likely an oversight.
    if (kcal == 0) {
      messenger.showSnackBar(
          SnackBar(content: Text(l.barcodeZeroKcalWarning(units.energyUnit))));
    }
    setState(() => _saving = true);
    try {
      final meals = ref.read(mealsRepositoryProvider);
      await ref.read(productsRepositoryProvider).saveManual(
            barcode: widget.barcode,
            name: name,
            kcalPer100g: kcal,
            refetch: widget.isTimeout || kcal == 0,
          );
      await meals.insertMeal(Meal(
        createdAt: DateTime.now(),
        photoPath: '',
        name: name,
        totalKcal: total,
        utensil: Utensil.fork,
        modelUsed: 'barcode',
        mealType: _mealType,
        source: MealSource.barcode,
        barcode: widget.barcode,
        items: [
          MealItem(
            name: name,
            weightG: _amount,
            kcalPer100g: kcal,
            totalKcal: total,
          ),
        ],
      ));
      if (!mounted) return;
      context.go('/history');
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.captureUnexpectedError)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_showForm ? l.barcodeEnterManually : l.barcodeNotFoundTitle),
        leading: _showForm
            ? BackButton(onPressed: () => setState(() => _showForm = false))
            : null,
      ),
      body: _showForm ? _buildForm(l) : _buildNotFound(l),
    );
  }

  Widget _buildNotFound(AppLocalizations l) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.search_off, size: 64, color: AppColors.subtle),
          const SizedBox(height: 16),
          Text(
            widget.isTimeout
                ? l.barcodeDbUnreachable
                : l.barcodeNoProduct(widget.barcode),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.subtle),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _openContribute,
            icon: const Icon(Icons.open_in_browser),
            label: Text(l.barcodeContribute),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => setState(() => _showForm = true),
            icon: const Icon(Icons.edit),
            label: Text(l.barcodeEnterManually),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(AppLocalizations l) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l.barcodeTitle(widget.barcode),
          style: const TextStyle(color: AppColors.subtle, fontSize: 12),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nameCtrl,
          autofocus: true,
          decoration: InputDecoration(labelText: l.barcodeProductNameStar),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _kcalCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: l.barcodeKcalPer100(units.energyUnit),
            suffixText: units.energyUnit,
          ),
          onChanged: (v) =>
              setState(() => _kcalPer100 = units.parser.energy(v) ?? 0),
        ),
        const SizedBox(height: 20),
        Text(l.barcodeHowMuch,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: () => _stepAmount(-1),
              icon: const Icon(Icons.remove_circle_outline),
              color: AppColors.primary,
            ),
            SizedBox(
              width: 130,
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
              onPressed: () => _stepAmount(1),
              icon: const Icon(Icons.add_circle_outline),
              color: AppColors.primary,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            l.barcodeTotal(units.energy(_totalKcal)),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.accent,
            ),
          ),
        ),
        if (!widget.pickMode) ...[
          const SizedBox(height: 16),
          MealTypeSelector(
            value: _mealType,
            onChanged: (t) => setState(() => _mealType = t),
          ),
        ],
        const SizedBox(height: 24),
        if (widget.pickMode)
          FilledButton.icon(
            onPressed: _addToDish,
            icon: const Icon(Icons.menu_book),
            label: Text(l.barcodeAddToDish),
          )
        else
          FilledButton.icon(
            onPressed: _saving ? null : _logManual,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(l.barcodeLogMeal),
          ),
      ],
    );
  }
}
