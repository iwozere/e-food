import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/analysis_result.dart';
import '../../models/enums.dart';
import '../../models/meal.dart';
import '../../models/meal_item.dart';

MealType _autoDetectMealType([DateTime? at]) => Meal.detectTypeFromTime(at);

class ResultsState {
  final List<MealItem> items;

  /// Stable widget identity for each entry of [items]. Items are immutable, so
  /// every edit creates a new object; keying on these instead keeps the text
  /// field (and keyboard focus) alive while the user types.
  final List<int> itemKeys;
  final String? notes;
  final bool utensilDetected;
  final String? scaleConfidence;
  final String photoPath;
  final Utensil utensil;
  final MealType mealType;
  final Set<int> editedIndices;

  const ResultsState({
    required this.items,
    required this.itemKeys,
    this.notes,
    required this.utensilDetected,
    this.scaleConfidence,
    required this.photoPath,
    required this.utensil,
    required this.mealType,
    this.editedIndices = const {},
  });

  double get totalKcal => items.fold(0.0, (sum, i) => sum + i.computedKcal);

  ResultsState copyWith({
    List<MealItem>? items,
    List<int>? itemKeys,
    String? notes,
    bool? utensilDetected,
    String? scaleConfidence,
    String? photoPath,
    Utensil? utensil,
    MealType? mealType,
    Set<int>? editedIndices,
  }) {
    return ResultsState(
      items: items ?? this.items,
      itemKeys: itemKeys ?? this.itemKeys,
      notes: notes ?? this.notes,
      utensilDetected: utensilDetected ?? this.utensilDetected,
      scaleConfidence: scaleConfidence ?? this.scaleConfidence,
      photoPath: photoPath ?? this.photoPath,
      utensil: utensil ?? this.utensil,
      mealType: mealType ?? this.mealType,
      editedIndices: editedIndices ?? this.editedIndices,
    );
  }
}

class ResultsNotifier extends Notifier<ResultsState> {
  ResultsNotifier(this._result);

  final AnalysisResult _result;
  int _nextKey = 0;

  @override
  ResultsState build() => ResultsState(
        items: List.of(_result.items),
        itemKeys: [for (final _ in _result.items) _nextKey++],
        notes: _result.notes,
        utensilDetected: _result.utensilDetected,
        scaleConfidence: _result.scaleConfidence,
        photoPath: _result.photoPath,
        utensil: Utensil.parse(_result.utensil),
        mealType: _autoDetectMealType(_result.capturedAt),
      );

  void updateItem(int index, MealItem updated) {
    final items = List.of(state.items);
    items[index] = updated.copyWith(totalKcal: updated.computedKcal);
    state = state.copyWith(
      items: items,
      editedIndices: {...state.editedIndices, index},
    );
  }

  void deleteItem(int index) {
    final items = List.of(state.items)..removeAt(index);
    final remapped = state.editedIndices
        .where((i) => i != index)
        .map((i) => i > index ? i - 1 : i)
        .toSet();
    state = state.copyWith(
      items: items,
      itemKeys: List.of(state.itemKeys)..removeAt(index),
      editedIndices: remapped,
    );
  }

  void addItem() {
    final items = List.of(state.items)
      ..add(MealItem(
        name: 'New item',
        weightG: 100,
        kcalPer100g: 0,
        totalKcal: 0,
        sortOrder: state.items.length,
      ));
    state = state.copyWith(
      items: items,
      itemKeys: [...state.itemKeys, _nextKey++],
    );
  }

  void updateNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  void updateMealType(MealType mealType) {
    state = state.copyWith(mealType: mealType);
  }
}

final resultsNotifierProvider =
    NotifierProvider.autoDispose<ResultsNotifier, ResultsState>(
  () => throw UnimplementedError('Override with ResultsNotifier(result)'),
);
