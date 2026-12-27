import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';

/// An ingredient chosen in [showIngredientPicker]: from the German (BLS) or
/// Swiss (SFCD) food database, a scanned barcode, or an empty row for manual
/// entry.
class PickedIngredient {
  final String name;
  final double kcalPer100g;

  /// Grams, when the source suggests an amount (barcode result screen).
  final double? weightG;

  /// manual | bls | swiss_fcd | off
  final String source;
  final String? barcode;
  final double? proteinPer100g;
  final double? carbsPer100g;
  final double? fatPer100g;

  const PickedIngredient({
    required this.name,
    required this.kcalPer100g,
    this.weightG,
    required this.source,
    this.barcode,
    this.proteinPer100g,
    this.carbsPer100g,
    this.fatPer100g,
  });

  const PickedIngredient.manual()
      : name = '',
        kcalPer100g = 0,
        weightG = null,
        source = 'manual',
        barcode = null,
        proteinPer100g = null,
        carbsPer100g = null,
        fatPer100g = null;

  /// From the map BarcodeResultScreen pops in pick mode.
  factory PickedIngredient.fromBarcodeResult(Map<String, dynamic> m) =>
      PickedIngredient(
        name: m['name'] as String? ?? '',
        kcalPer100g: (m['kcalPer100g'] as double?) ?? 0,
        weightG: m['weightG'] as double?,
        source: 'off',
        barcode: m['barcode'] as String?,
        proteinPer100g: m['proteinPer100g'] as double?,
        carbsPer100g: m['carbsPer100g'] as double?,
        fatPer100g: m['fatPer100g'] as double?,
      );
}

/// BLS results first, then SFCD ones whose shown name BLS doesn't already
/// list (case-insensitive), so the same food isn't offered twice.
@visibleForTesting
List<PickedIngredient> mergePickerResults(
    List<PickedIngredient> bls, List<PickedIngredient> sfcd) {
  final seen = {for (final r in bls) r.name.toLowerCase()};
  return [
    ...bls,
    for (final r in sfcd)
      if (seen.add(r.name.toLowerCase())) r,
  ];
}

sealed class _Choice {}

class _Picked extends _Choice {
  final PickedIngredient value;
  _Picked(this.value);
}

class _Scan extends _Choice {}

/// Lets the user add an ingredient by food-database search, barcode scan or
/// manual entry. Returns null when dismissed.
Future<PickedIngredient?> showIngredientPicker(BuildContext context) async {
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => const _IngredientPickerSheet(),
  );
  if (!context.mounted) return null;
  switch (choice) {
    case _Picked(:final value):
      return value;
    case _Scan():
      final result = await context
          .push<Map<String, dynamic>?>('/scan', extra: {'pickMode': true});
      return result == null ? null : PickedIngredient.fromBarcodeResult(result);
    case null:
      return null;
  }
}

class _IngredientPickerSheet extends ConsumerStatefulWidget {
  const _IngredientPickerSheet();

  @override
  ConsumerState<_IngredientPickerSheet> createState() =>
      _IngredientPickerSheetState();
}

class _IngredientPickerSheetState extends ConsumerState<_IngredientPickerSheet> {
  final _searchCtrl = TextEditingController();
  List<PickedIngredient> _results = [];
  bool _searching = false;
  Timer? _debounce;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onQueryChanged(String q) {
    _debounce?.cancel();
    if (q.trim().isEmpty) {
      setState(() {
        _results = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final languageCode = Localizations.localeOf(context).languageCode;
      final bls = await ref
          .read(blsServiceProvider)
          .search(q.trim(), languageCode: languageCode);
      final sfcd = await ref.read(sfcdServiceProvider).search(q.trim());
      if (!mounted) return;
      setState(() {
        _results = mergePickerResults([
          for (final r in bls)
            PickedIngredient(
              name: r.name,
              kcalPer100g: r.kcalPer100g,
              source: 'bls',
              proteinPer100g: r.proteinPer100g,
              carbsPer100g: r.carbsPer100g,
              fatPer100g: r.fatPer100g,
            ),
        ], [
          for (final r in sfcd)
            PickedIngredient(
              name: r.name,
              kcalPer100g: r.kcalPer100g,
              source: 'swiss_fcd',
              proteinPer100g: r.proteinPer100g,
              carbsPer100g: r.carbsPer100g,
              fatPer100g: r.fatPer100g,
            ),
        ]);
        _searching = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: l.editorSearchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            if (_searching)
              const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              )
            else if (_results.isNotEmpty)
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (_, i) {
                    final r = _results[i];
                    return ListTile(
                      title: Text(r.name),
                      trailing: Text(context.units.energyDensity(r.kcalPer100g),
                          style: const TextStyle(color: AppColors.subtle)),
                      onTap: () => Navigator.pop(context, _Picked(r)),
                    );
                  },
                ),
              )
            else if (_searchCtrl.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.editorNoResults,
                    style: const TextStyle(color: AppColors.subtle)),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: Text(l.captureScanBarcode),
              onTap: () => Navigator.pop(context, _Scan()),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l.barcodeEnterManually),
              onTap: () => Navigator.pop(
                  context, _Picked(const PickedIngredient.manual())),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
