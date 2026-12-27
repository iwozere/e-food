import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/kitchen_prefs.dart';
import '../../core/services/pantry_matching.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../core/units/units.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/dish_item.dart';

/// After "Cook this" is saved (CR-07-D): offers to take what the dish used out
/// of the fridge. Does nothing when the setting is off or nothing matches.
Future<void> offerPantryDeduction(
    BuildContext context, WidgetRef ref, List<DishItem> used) async {
  final prefs = await ref.read(kitchenPrefsProvider.future);
  if (!prefs.autoDeduct) return;
  final pantry = await ref.read(pantryRepositoryProvider).getAll();
  final plan = planPantryDeduction(used, pantry);
  if (plan.isEmpty || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    builder: (_) => PantryDeductSheet(plan: plan),
  );
}

class PantryDeductSheet extends ConsumerStatefulWidget {
  final List<PantryUsage> plan;
  const PantryDeductSheet({super.key, required this.plan});

  @override
  ConsumerState<PantryDeductSheet> createState() => _PantryDeductSheetState();
}

class _PantryDeductSheetState extends ConsumerState<PantryDeductSheet>
    with UnitFields {
  late final _include = {for (final u in widget.plan) u.item.id!};

  /// Grams left per item with a known amount; the fields show them in the
  /// user's units.
  late final _leftG = {
    for (final u in widget.plan)
      if (u.remainingG != null) u.item.id!: u.remainingG!,
  };
  late final _left = {for (final id in _leftG.keys) id: TextEditingController()};

  @override
  void fillUnitFields(UnitFormatter units, {required bool first}) {
    for (final MapEntry(:key, :value) in _leftG.entries) {
      _left[key]!.text = units.weightValue(value);
    }
  }

  /// Items without a known amount: true = used up.
  final _usedUp = <int, bool>{};
  bool _dontAsk = false;

  @override
  void dispose() {
    for (final c in _left.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _finish({required bool apply}) async {
    if (_dontAsk) {
      await ref.read(kitchenPrefsProvider.notifier).setAutoDeduct(false);
    }
    if (apply) {
      final quantities = <int, double>{};
      final usedUp = <int>{};
      for (final u in widget.plan) {
        final id = u.item.id!;
        if (!_include.contains(id)) continue;
        final left = _leftG[id];
        if (left != null) {
          left <= 0 ? usedUp.add(id) : quantities[id] = left;
        } else if (_usedUp[id] ?? false) {
          usedUp.add(id);
        }
      }
      await ref
          .read(pantryRepositoryProvider)
          .applyUsage(quantities: quantities, usedUp: usedUp);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.deductTitle,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(l.deductBody,
                  style: const TextStyle(color: AppColors.subtle)),
              const SizedBox(height: 8),
              for (final u in widget.plan) _row(l, u),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _dontAsk,
                onChanged: (v) => setState(() => _dontAsk = v ?? false),
                title: Text(l.deductDontAsk),
              ),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _finish(apply: false),
                    child: Text(l.deductSkip),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _finish(apply: true),
                    child: Text(l.deductUpdate),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(AppLocalizations l, PantryUsage u) {
    final id = u.item.id!;
    final on = _include.contains(id);
    final ctrl = _left[id];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Checkbox(
          value: on,
          onChanged: (v) => setState(() {
            v == true ? _include.add(id) : _include.remove(id);
          }),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(u.item.name,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (u.usedG > 0)
              Text('− ${units.weight(u.usedG)}',
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.subtle)),
            // No amount on record: ask instead, under the name so the two
            // choices have the full width.
            if (ctrl == null) ...[
              const SizedBox(height: 4),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: true, label: Text(l.deductUsedUp)),
                  ButtonSegment(value: false, label: Text(l.deductStillSome)),
                ],
                selected: {_usedUp[id] ?? false},
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                onSelectionChanged: on
                    ? (s) => setState(() => _usedUp[id] = s.first)
                    : null,
              ),
            ],
          ]),
        ),
        if (ctrl != null)
          SizedBox(
            width: 104,
            child: TextField(
              controller: ctrl,
              enabled: on,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: const [DecimalInputFormatter()],
              decoration: InputDecoration(
                  isDense: true,
                  labelText: l.deductLeft,
                  suffixText: units.weightUnit),
              onChanged: (v) => _leftG[id] = units.parser.weight(v) ?? 0,
            ),
          ),
      ]),
    );
  }
}
