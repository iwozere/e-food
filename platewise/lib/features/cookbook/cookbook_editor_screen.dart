import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/kitchen_measures.dart';
import '../../core/units/kitchen_measures_provider.dart';
import '../../core/units/unit_prefs_provider.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/cookbook_step.dart';
import '../shared/ingredient_editor_row.dart';
import '../shared/ingredient_picker_sheet.dart';
import '../shared/photo_picker_field.dart';

/// Creates or edits a cookbook recipe.
///
/// [initial] with an id edits that recipe; without one it is an unsaved draft
/// (from an import or a barcode scan) that the user reviews before saving.
class CookbookEditorScreen extends ConsumerStatefulWidget {
  final CookbookRecipe? initial;
  const CookbookEditorScreen({super.key, this.initial});

  @override
  ConsumerState<CookbookEditorScreen> createState() =>
      _CookbookEditorScreenState();
}

class _StepDraft {
  final key = UniqueKey();
  final TextEditingController ctrl;
  final int? timerSeconds;
  _StepDraft(String text, {this.timerSeconds})
      : ctrl = TextEditingController(text: text);
}

class _CookbookEditorScreenState extends ConsumerState<CookbookEditorScreen> {
  final _nameCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _prepCtrl = TextEditingController();
  final _cookCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late int _servings;
  String? _photoPath;
  late List<CookbookIngredient> _ingredients;
  late List<UniqueKey> _ingredientKeys;
  late List<_StepDraft> _steps;
  bool _saving = false;

  bool get _isEdit => widget.initial?.id != null;

  @override
  void initState() {
    super.initState();
    final r = widget.initial;
    _nameCtrl.text = r?.name ?? '';
    _descriptionCtrl.text = r?.description ?? '';
    _prepCtrl.text = r?.prepMin?.toString() ?? '';
    _cookCtrl.text = r?.cookMin?.toString() ?? '';
    _tagsCtrl.text = r?.tags.join(', ') ?? '';
    _notesCtrl.text = r?.notes ?? '';
    _servings = r?.servings ?? 2;
    _photoPath = r?.photoPath;
    _ingredients = [...?r?.ingredients];
    _ingredientKeys = [for (final _ in _ingredients) UniqueKey()];
    _steps = [
      for (final s in r?.steps ?? const <CookbookStep>[])
        _StepDraft(s.text, timerSeconds: s.timerSeconds),
    ];
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _descriptionCtrl,
      _prepCtrl,
      _cookCtrl,
      _tagsCtrl,
      _notesCtrl,
    ]) {
      c.dispose();
    }
    for (final s in _steps) {
      s.ctrl.dispose();
    }
    super.dispose();
  }

  double get _totalKcal => _ingredients.fold(0.0, (s, i) => s + i.totalKcal);

  static String? _text(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _pickPhoto(ImageSource source) async {
    final dest = await pickAndSavePhoto(context, ref, source);
    if (dest != null && mounted) setState(() => _photoPath = dest);
  }

  Future<void> _addIngredient() async {
    final p = await showIngredientPicker(context);
    if (p == null || !mounted) return;
    setState(() {
      _ingredients.add(CookbookIngredient(
        name: p.name,
        grams: p.weightG ?? 100,
        kcalPer100g: p.kcalPer100g,
        proteinPer100g: p.proteinPer100g,
        carbsPer100g: p.carbsPer100g,
        fatPer100g: p.fatPer100g,
        source: p.source,
        barcode: p.barcode,
      ));
      _ingredientKeys.add(UniqueKey());
    });
  }

  Future<void> _replaceIngredient(int index) async {
    final p = await showIngredientPicker(context);
    if (p == null || !mounted) return;
    final old = _ingredients[index];
    setState(() {
      _ingredients[index] = old.copyWith(
        // Keep the user's grams; take name and nutrition from the match.
        name: p.name.isEmpty ? old.name : p.name,
        kcalPer100g: p.source == 'manual' ? old.kcalPer100g : p.kcalPer100g,
        proteinPer100g: p.proteinPer100g,
        carbsPer100g: p.carbsPer100g,
        fatPer100g: p.fatPer100g,
        source: p.source,
        barcode: p.barcode,
      );
      // New key: the row's text fields must pick up the replaced values.
      _ingredientKeys[index] = UniqueKey();
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    String? problem;
    if (name.isEmpty) {
      problem = l.cookbookNameRequired;
    } else if (_ingredients.isEmpty) {
      problem = l.cookbookIngredientsRequired;
    } else {
      // A kitchen measure without its weight would save wrong grams.
      final unresolved = [
        for (final i in _ingredients)
          if (_toValues(i).measureUnresolved) i.name,
      ];
      if (unresolved.isNotEmpty) {
        problem = l.measureMissingOnSave(unresolved.join(', '));
      }
    }
    if (problem != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final base = widget.initial ??
          CookbookRecipe(name: name, createdAt: now, updatedAt: now);
      final recipe = base.copyWith(
        name: name,
        description: _text(_descriptionCtrl),
        servings: _servings,
        prepMin: int.tryParse(_prepCtrl.text.trim()),
        cookMin: int.tryParse(_cookCtrl.text.trim()),
        tags: CookbookRecipe.parseTags(_tagsCtrl.text),
        photoPath: _photoPath,
        notes: _text(_notesCtrl),
        updatedAt: now,
        ingredients: _ingredients,
        steps: [
          for (final s in _steps)
            if (s.ctrl.text.trim().isNotEmpty)
              CookbookStep(text: s.ctrl.text.trim(), timerSeconds: s.timerSeconds),
        ],
      );
      final repo = ref.read(cookbookRepositoryProvider);
      if (_isEdit) {
        await repo.updateRecipe(recipe);
        if (mounted) context.pop();
      } else {
        final id = await repo.insertRecipe(recipe.copyWith(createdAt: now));
        if (mounted) context.pushReplacement('/cookbook/$id');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static IngredientValues _toValues(CookbookIngredient i) => IngredientValues(
        name: i.name,
        weightG: i.grams,
        kcalPer100g: i.kcalPer100g,
        proteinPer100g: i.proteinPer100g,
        carbsPer100g: i.carbsPer100g,
        fatPer100g: i.fatPer100g,
        source: i.source,
        displayUnit: KitchenUnit.fromDb(i.displayUnit),
        displayAmount: i.displayAmount,
        gramsPerUnit: i.gramsPerUnit,
      );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final estimated = _ingredients.where((i) => i.isEstimate).length;
    final measures = ref.watch(unitPrefsProvider).kitchenMeasures
        ? ref.watch(kitchenMeasuresProvider).value
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit
            ? l.cookbookEdit
            : (widget.initial?.sourceKind ?? RecipeSourceKind.manual) !=
                    RecipeSourceKind.manual
                ? l.cookbookReviewTitle
                : l.cookbookNew),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Text(l.actionSave,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              PhotoPickerField(path: _photoPath, onPick: _pickPhoto),
              const SizedBox(height: 16),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: l.cookbookNameLabel),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text(l.cookbookServingsLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  onPressed:
                      _servings > 1 ? () => setState(() => _servings--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$_servings',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  onPressed:
                      _servings < 50 ? () => setState(() => _servings++) : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ]),
              Text(l.cookbookServingsHint,
                  style: const TextStyle(fontSize: 12, color: AppColors.subtle)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _prepCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: l.cookbookPrepMinutes, suffixText: 'min'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _cookCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: l.cookbookCookMinutes, suffixText: 'min'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: _tagsCtrl,
                decoration: InputDecoration(
                    labelText: l.cookbookTagsLabel, hintText: l.cookbookTagsHint),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionCtrl,
                maxLines: 2,
                decoration:
                    InputDecoration(labelText: l.cookbookDescriptionLabel),
              ),
              const SizedBox(height: 20),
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
              if (estimated > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(l.cookbookReviewEstimated(estimated),
                      style: const TextStyle(color: AppColors.warning)),
                ),
              for (var i = 0; i < _ingredients.length; i++)
                IngredientEditorRow(
                  key: _ingredientKeys[i],
                  value: _toValues(_ingredients[i]),
                  measures: measures,
                  note: _ingredients[i].originalText,
                  extraAction: IconButton(
                    tooltip: l.cookbookSearchInstead,
                    icon: const Icon(Icons.manage_search, color: AppColors.primary),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _replaceIngredient(i),
                  ),
                  onChanged: (v) => setState(() {
                    _ingredients[i] = _ingredients[i].copyWith(
                      name: v.name,
                      grams: v.weightG,
                      kcalPer100g: v.kcalPer100g,
                      proteinPer100g: v.proteinPer100g,
                      carbsPer100g: v.carbsPer100g,
                      fatPer100g: v.fatPer100g,
                      source: v.source,
                      displayUnit: v.displayUnit?.name,
                      displayAmount: v.displayAmount,
                      gramsPerUnit: v.gramsPerUnit,
                    );
                  }),
                  onDelete: () => setState(() {
                    _ingredients.removeAt(i);
                    _ingredientKeys.removeAt(i);
                  }),
                ),
              if (_ingredients.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(l.editorNoIngredients,
                        style: const TextStyle(color: AppColors.subtle)),
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l.cookbookSteps,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: () => setState(() => _steps.add(_StepDraft(''))),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l.actionAdd),
                  ),
                ],
              ),
              ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) =>
                    setState(() => _steps.insert(to, _steps.removeAt(from))),
                children: [
                  for (var i = 0; i < _steps.length; i++)
                    Padding(
                      key: _steps[i].key,
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 14, right: 4),
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                child: Text('${i + 1}',
                                    style: const TextStyle(fontSize: 12)),
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _steps[i].ctrl,
                              minLines: 1,
                              maxLines: 5,
                              decoration: InputDecoration(
                                  hintText: l.cookbookStepHint),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(() {
                              _steps.removeAt(i).ctrl.dispose();
                            }),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l.resultsNotesLabel),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
        Container(
          color: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(l.editorTotalKcal(context.units.energy(_totalKcal)),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                    l.cookbookKcalPerServing(context.units.energy((_servings > 0 ? _totalKcal / _servings : 0))),
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: Colors.white70)),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}
