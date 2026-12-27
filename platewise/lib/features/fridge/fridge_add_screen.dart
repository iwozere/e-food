import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/food_synonyms.dart';
import '../../core/services/pantry_matching.dart';
import '../../core/services/providers.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/pantry_item.dart';
import '../shared/ingredient_picker_sheet.dart';
import 'fridge_view.dart';

/// "Type products" (CR-07-B.2): a quick list parsed locally, or one product
/// from the food database (text search or barcode).
class FridgeAddScreen extends ConsumerStatefulWidget {
  const FridgeAddScreen({super.key});

  @override
  ConsumerState<FridgeAddScreen> createState() => _FridgeAddScreenState();
}

class _FridgeAddScreenState extends ConsumerState<FridgeAddScreen> {
  final _text = TextEditingController();
  PantryLocation _location = PantryLocation.fridge;
  List<QuickListEntry> _entries = const [];
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  PantryItem _item(String name,
      {double? grams,
      String? barcode,
      double? kcal,
      double? protein,
      double? carbs,
      double? fat,
      String source = PantrySource.manual}) {
    final now = DateTime.now();
    return PantryItem(
      name: name,
      matchKey: normaliseFoodName(name),
      quantityG: grams,
      location: _location,
      source: source,
      barcode: barcode,
      kcalPer100g: kcal,
      proteinPer100g: protein,
      carbsPer100g: carbs,
      fatPer100g: fat,
      addedAt: now,
      updatedAt: now,
    );
  }

  Future<void> _addList() async {
    if (_entries.isEmpty) return;
    setState(() => _saving = true);
    final repo = ref.read(pantryRepositoryProvider);
    for (final e in _entries) {
      await repo.addOrMerge(_item(e.name, grams: e.grams));
    }
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.fridgeAdded(_entries.length))));
    context.pop();
  }

  Future<void> _addFromDatabase() async {
    final picked = await showIngredientPicker(context);
    if (picked == null || !mounted) return;
    await ref.read(pantryRepositoryProvider).addOrMerge(_item(
          picked.name,
          grams: picked.weightG,
          barcode: picked.barcode,
          kcal: picked.kcalPer100g > 0 ? picked.kcalPer100g : null,
          protein: picked.proteinPer100g,
          carbs: picked.carbsPer100g,
          fat: picked.fatPer100g,
          source: picked.barcode != null
              ? PantrySource.barcode
              : PantrySource.manual,
        ));
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.fridgeScanAdded(picked.name))));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.fridgeAddTitle),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l.fridgeAddTo,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SegmentedButton<PantryLocation>(
            segments: [
              for (final p in PantryLocation.values)
                ButtonSegment(
                  value: p,
                  label: Text(pantryLocationLabel(l, p),
                      overflow: TextOverflow.ellipsis),
                ),
            ],
            selected: {_location},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _location = s.first),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _text,
            minLines: 4,
            maxLines: 10,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.fridgeQuickListLabel,
              hintText: l.fridgeQuickListHint,
              helperText: l.fridgeQuickListHelp,
              helperMaxLines: 3,
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _entries = parseQuickList(v)),
          ),
          if (_entries.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in _entries)
                Chip(
                  label: Text(e.grams == null
                      ? e.name
                      : '${e.name} · ${context.units.weight(e.grams!)}'),
                  visualDensity: VisualDensity.compact,
                ),
            ]),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _entries.isEmpty || _saving ? null : _addList,
            icon: const Icon(Icons.add),
            label: Text(l.fridgeAddCount(_entries.length)),
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addFromDatabase,
            icon: const Icon(Icons.search),
            label: Text(l.fridgeSearchDatabase),
          ),
        ],
      ),
    );
  }
}
