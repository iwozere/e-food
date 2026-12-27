import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/food_synonyms.dart';
import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/util/decimal_input_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../../models/pantry_item.dart';

final fridgeItemsProvider =
    FutureProvider.autoDispose<List<PantryItem>>((ref) {
  ref.watch(pantryChangesProvider);
  return ref.read(pantryRepositoryProvider).getAll();
});

String pantryLocationLabel(AppLocalizations l, PantryLocation loc) =>
    switch (loc) {
      PantryLocation.fridge => l.fridgeLocationFridge,
      PantryLocation.freezer => l.fridgeLocationFreezer,
      PantryLocation.pantry => l.fridgeLocationPantry,
    };

IconData pantryLocationIcon(PantryLocation loc) => switch (loc) {
      PantryLocation.fridge => Icons.kitchen_outlined,
      PantryLocation.freezer => Icons.ac_unit,
      PantryLocation.pantry => Icons.inventory_2_outlined,
    };

/// Kitchen › Fridge (CR-07-A.2): what is at home, by place, soonest expiry
/// first.
class FridgeView extends ConsumerStatefulWidget {
  const FridgeView({super.key});

  /// The "+" menu: scan a photo, scan barcodes, or type products.
  static void showAddMenu(BuildContext context) {
    final l = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l.fridgeScanPhoto),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/fridge/scan-photo');
            },
          ),
          ListTile(
            leading: const Icon(Icons.qr_code_scanner),
            title: Text(l.fridgeScanBarcodes),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/fridge/scan');
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(l.fridgeTypeProducts),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/fridge/add');
            },
          ),
        ]),
      ),
    );
  }

  @override
  ConsumerState<FridgeView> createState() => _FridgeViewState();
}

class _FridgeViewState extends ConsumerState<FridgeView> {
  final _selected = <int>{};
  bool get _selecting => _selected.isNotEmpty;

  void _toggle(PantryItem i) => setState(() {
        if (!_selected.remove(i.id)) _selected.add(i.id!);
      });

  Future<void> _delete(List<PantryItem> items) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(pantryRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(items.map((i) => i.id!));
    setState(_selected.clear);
    messenger.showSnackBar(SnackBar(
      content: Text(l.fridgeRemoved(items.length)),
      action: SnackBarAction(
        label: l.actionRestore,
        onPressed: () async {
          for (final i in items) {
            await repo.addOrMerge(i);
          }
        },
      ),
    ));
  }

  Future<void> _moveSelected() async {
    final l = AppLocalizations.of(context);
    final to = await showModalBottomSheet<PantryLocation>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final loc in PantryLocation.values)
            ListTile(
              leading: Icon(pantryLocationIcon(loc)),
              title: Text(pantryLocationLabel(l, loc)),
              onTap: () => Navigator.pop(ctx, loc),
            ),
        ]),
      ),
    );
    if (to == null) return;
    await ref.read(pantryRepositoryProvider).move(_selected, to);
    setState(_selected.clear);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(fridgeItemsProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(l.commonError('$e'))),
      data: (items) {
        if (items.isEmpty) return const _EmptyFridge();
        _selected.retainAll(items.map((i) => i.id));
        final today = DateTime.now();
        return Column(children: [
          _selecting
              ? _SelectionBar(
                  count: _selected.length,
                  onClear: () => setState(_selected.clear),
                  onDelete: () => _delete(
                      items.where((i) => _selected.contains(i.id)).toList()),
                  onMove: _moveSelected,
                  onFindRecipes: () => context.push('/fridge/cook',
                      extra: _selected.toSet()),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => context.push('/fridge/cook'),
                      icon: const Icon(Icons.restaurant_menu),
                      label: Text(l.fridgeWhatCanICook),
                    ),
                  ),
                ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (final loc in PantryLocation.values)
                  if (items.any((i) => i.location == loc)) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Row(children: [
                        Icon(pantryLocationIcon(loc),
                            size: 18, color: AppColors.subtle),
                        const SizedBox(width: 6),
                        Text(pantryLocationLabel(l, loc),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.subtle)),
                      ]),
                    ),
                    for (final i in items.where((i) => i.location == loc))
                      Dismissible(
                        key: ValueKey('pantry-${i.id}'),
                        direction: _selecting
                            ? DismissDirection.none
                            : DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white),
                        ),
                        onDismissed: (_) => _delete([i]),
                        child: _PantryTile(
                          item: i,
                          today: today,
                          selected: _selected.contains(i.id),
                          selecting: _selecting,
                          onTap: () => _selecting
                              ? _toggle(i)
                              : showPantryItemSheet(context, ref, i),
                          onLongPress: () {
                            HapticFeedback.selectionClick();
                            _toggle(i);
                          },
                        ),
                      ),
                  ],
              ],
            ),
          ),
        ]);
      },
    );
  }
}

class _SelectionBar extends StatelessWidget {
  final int count;
  final VoidCallback onClear;
  final VoidCallback onDelete;
  final VoidCallback onMove;
  final VoidCallback onFindRecipes;
  const _SelectionBar({
    required this.count,
    required this.onClear,
    required this.onDelete,
    required this.onMove,
    required this.onFindRecipes,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      color: AppColors.primary.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(children: [
          IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close),
              tooltip: l.actionCancel),
          Expanded(
            child: Text(l.fridgeSelected(count),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          IconButton(
              onPressed: onFindRecipes,
              icon: const Icon(Icons.restaurant_menu),
              tooltip: l.fridgeFindRecipes),
          IconButton(
              onPressed: onMove,
              icon: const Icon(Icons.drive_file_move_outline),
              tooltip: l.fridgeMoveTo),
          IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: l.actionDelete),
        ]),
      ),
    );
  }
}

class _PantryTile extends StatelessWidget {
  final PantryItem item;
  final DateTime today;
  final bool selected;
  final bool selecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _PantryTile({
    required this.item,
    required this.today,
    required this.selected,
    required this.selecting,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final q = item.quantityG;
    return ListTile(
      selected: selected,
      selectedTileColor: AppColors.primary.withValues(alpha: 0.08),
      leading: selecting
          ? Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : AppColors.subtle)
          : null,
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(q == null ? l.fridgeSome : l.gramsValue(q.round())),
      trailing: ExpiryBadge(days: item.daysUntilExpiry(today)),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

/// Days until a product expires: red from one day, amber up to three.
class ExpiryBadge extends StatelessWidget {
  final int? days;
  const ExpiryBadge({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final d = days;
    if (d == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final color = d <= 1
        ? Colors.red.shade700
        : d <= 3
            ? AppColors.warning
            : AppColors.subtle;
    final text = d < 0
        ? l.fridgeExpired
        : d == 0
            ? l.fridgeExpiresToday
            : l.fridgeExpiresInDays(d);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12, color: color, fontWeight: FontWeight.w600)),
    );
  }
}

class _EmptyFridge extends StatelessWidget {
  const _EmptyFridge();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.kitchen_outlined, size: 56, color: AppColors.subtle),
          const SizedBox(height: 12),
          Text(l.fridgeEmptyTitle,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(l.fridgeEmptyBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.subtle)),
        ]),
      ),
    );
  }
}

/// Edit a fridge item: name, grams, place and best-before date.
Future<void> showPantryItemSheet(
    BuildContext context, WidgetRef ref, PantryItem item) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PantryItemSheet(item: item),
  );
}

class _PantryItemSheet extends ConsumerStatefulWidget {
  final PantryItem item;
  const _PantryItemSheet({required this.item});

  @override
  ConsumerState<_PantryItemSheet> createState() => _PantryItemSheetState();
}

class _PantryItemSheetState extends ConsumerState<_PantryItemSheet> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _grams = TextEditingController(
      text: widget.item.quantityG?.round().toString() ?? '');
  late PantryLocation _location = widget.item.location;
  late DateTime? _expires = widget.item.expiresOn;

  @override
  void dispose() {
    _name.dispose();
    _grams.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expires ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _expires = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final grams =
        double.tryParse(_grams.text.trim().replaceAll(',', '.'));
    await ref.read(pantryRepositoryProvider).update(widget.item.copyWith(
          name: name,
          matchKey: normaliseFoodName(name),
          quantityG: grams != null && grams > 0 ? grams : null,
          location: _location,
          expiresOn: _expires,
        ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final loc = MaterialLocalizations.of(context);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.fridgeEditItem,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.fridgeItemName),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _grams,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [DecimalInputFormatter()],
              decoration: InputDecoration(
                  labelText: l.fridgeItemGrams, suffixText: 'g'),
            ),
            const SizedBox(height: 16),
            SegmentedButton<PantryLocation>(
              segments: [
                for (final p in PantryLocation.values)
                  ButtonSegment(
                    value: p,
                    icon: Icon(pantryLocationIcon(p), size: 18),
                    label: Text(pantryLocationLabel(l, p),
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
              selected: {_location},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _location = s.first),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(l.fridgeItemExpires),
              subtitle: Text(_expires == null
                  ? l.fridgeItemNoDate
                  : loc.formatMediumDate(_expires!)),
              trailing: _expires == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _expires = null),
                    ),
              onTap: _pickDate,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _save, child: Text(l.actionSave)),
          ],
        ),
      ),
    );
  }
}
