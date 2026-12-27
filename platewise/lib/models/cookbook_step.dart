/// One instruction of a [CookbookRecipe].
class CookbookStep {
  final int? id;
  final int? recipeId;
  final int sortOrder;
  final String text;

  /// Optional countdown for this step (used by cook mode).
  final int? timerSeconds;

  const CookbookStep({
    this.id,
    this.recipeId,
    this.sortOrder = 0,
    required this.text,
    this.timerSeconds,
  });

  static const _absent = Object();

  CookbookStep copyWith({
    Object? id = _absent,
    Object? recipeId = _absent,
    int? sortOrder,
    String? text,
    Object? timerSeconds = _absent,
  }) =>
      CookbookStep(
        id: id == _absent ? this.id : id as int?,
        recipeId: recipeId == _absent ? this.recipeId : recipeId as int?,
        sortOrder: sortOrder ?? this.sortOrder,
        text: text ?? this.text,
        timerSeconds:
            timerSeconds == _absent ? this.timerSeconds : timerSeconds as int?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        if (recipeId != null) 'recipe_id': recipeId,
        'sort_order': sortOrder,
        'text': text,
        'timer_seconds': timerSeconds,
      };

  factory CookbookStep.fromMap(Map<String, dynamic> map) => CookbookStep(
        id: map['id'] as int?,
        recipeId: map['recipe_id'] as int?,
        sortOrder: map['sort_order'] as int? ?? 0,
        text: map['text'] as String,
        timerSeconds: map['timer_seconds'] as int?,
      );
}
