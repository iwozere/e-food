import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/enums.dart';
import '../../models/meal.dart';
import '../../models/meal_item.dart';
import '../../widgets/meal_type_selector.dart';
import '../../widgets/total_banner.dart';
import '../results/ingredient_card.dart';

class MealEditScreen extends ConsumerStatefulWidget {
  final Meal meal;
  const MealEditScreen({super.key, required this.meal});

  @override
  ConsumerState<MealEditScreen> createState() => _MealEditScreenState();
}

class _MealEditScreenState extends ConsumerState<MealEditScreen> {
  late List<MealItem> _items;
  // Stable widget identity per item, so editing never recreates a card.
  late List<int> _itemKeys;
  int _nextKey = 0;
  late List<double> _originalKcal; // per-item baseline for "edited" badge
  late Set<int> _editedIndices;
  late MealType _mealType;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _items = List.of(widget.meal.items);
    _itemKeys = [for (final _ in _items) _nextKey++];
    _originalKcal = _items.map((i) => i.kcalPer100g).toList();
    _editedIndices = {};
    _mealType = widget.meal.mealType ?? Meal.detectTypeFromTime();
    _notesCtrl = TextEditingController(text: widget.meal.notes ?? '');
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _totalKcal => _items.fold(0.0, (s, i) => s + i.computedKcal);

  void _updateItem(int index, MealItem updated) {
    setState(() {
      _items[index] = updated.copyWith(totalKcal: updated.computedKcal);
      if (index < _originalKcal.length &&
          updated.kcalPer100g != _originalKcal[index]) {
        _editedIndices = {..._editedIndices, index};
      } else {
        _editedIndices = ({..._editedIndices}..remove(index));
      }
    });
  }

  void _deleteItem(int index) {
    setState(() {
      _items.removeAt(index);
      _itemKeys.removeAt(index);
      _originalKcal.removeAt(index);
      _editedIndices = _editedIndices
          .where((i) => i != index)
          .map((i) => i > index ? i - 1 : i)
          .toSet();
    });
  }

  void _addItem() {
    setState(() {
      _items.add(MealItem(
        name: AppLocalizations.of(context).mealEditNewItem,
        weightG: 100,
        kcalPer100g: 0,
        totalKcal: 0,
        sortOrder: _items.length,
      ));
      _itemKeys.add(_nextKey++);
      _originalKcal.add(0);
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final notes = _notesCtrl.text.trim();
      await ref.read(mealsRepositoryProvider).updateMeal(
            widget.meal.copyWith(
              items: _items,
              totalKcal: _totalKcal,
              mealType: _mealType,
              notes: notes.isEmpty ? null : notes,
            ),
          );
      if (!mounted) return;
      context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.mealEditTitle),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: TotalBanner(totalKcal: _totalKcal)),
          SliverList.builder(
            itemCount: _items.length,
            itemBuilder: (context, i) {
              final item = _items[i];
              return IngredientCard(
                key: ValueKey(_itemKeys[i]),
                item: item,
                isEdited: _editedIndices.contains(i),
                onChanged: (updated) => _updateItem(i, updated),
                onDelete: () => _deleteItem(i),
              );
            },
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: OutlinedButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: Text(l.resultsAddItem),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: MealTypeSelector(
              value: _mealType,
              onChanged: (t) => setState(() => _mealType = t),
              showLabel: true,
            ),
          ),
          SliverToBoxAdapter(child: _NotesField(controller: _notesCtrl)),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      bottomNavigationBar: _SaveBar(saving: _saving, onSave: _save),
    );
  }
}

// ── Notes field ───────────────────────────────────────────────────────────────

class _NotesField extends StatelessWidget {
  final TextEditingController controller;
  const _NotesField({required this.controller});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: l.resultsNotesLabel,
          hintText: l.resultsNotesHint,
        ),
        maxLines: 2,
      ),
    );
  }
}

// ── Save bar ──────────────────────────────────────────────────────────────────

class _SaveBar extends StatelessWidget {
  final bool saving;
  final VoidCallback onSave;
  const _SaveBar({required this.saving, required this.onSave});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: FilledButton(
          onPressed: saving ? null : onSave,
          child: saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              : Text(AppLocalizations.of(context).mealEditSaveChanges),
        ),
      ),
    );
  }
}
