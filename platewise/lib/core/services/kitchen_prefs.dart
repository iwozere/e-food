import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pantry_matching.dart';

/// Dietary preferences passed to recipe ideas (CR-07-C).
abstract final class DietFlag {
  static const vegetarian = 'vegetarian';
  static const vegan = 'vegan';
  static const noPork = 'no_pork';
  static const glutenFree = 'gluten_free';
  static const all = [vegetarian, vegan, noPork, glutenFree];
}

/// Settings → Kitchen (CR-07).
class KitchenPrefs {
  final List<String> staples;
  final Set<String> diet;
  final bool autoDeduct;

  /// Servings last asked for in "What can I cook?".
  final int lastServings;

  const KitchenPrefs({
    this.staples = defaultPantryStaples,
    this.diet = const {},
    this.autoDeduct = true,
    this.lastServings = 2,
  });

  KitchenPrefs copyWith({
    List<String>? staples,
    Set<String>? diet,
    bool? autoDeduct,
    int? lastServings,
  }) =>
      KitchenPrefs(
        staples: staples ?? this.staples,
        diet: diet ?? this.diet,
        autoDeduct: autoDeduct ?? this.autoDeduct,
        lastServings: lastServings ?? this.lastServings,
      );
}

class KitchenPrefsNotifier extends AsyncNotifier<KitchenPrefs> {
  static const _staples = 'pantry_staples';
  static const _diet = 'dietary_flags';
  static const _autoDeduct = 'pantry_auto_deduct';
  static const _servings = 'cook_find_servings';

  @override
  Future<KitchenPrefs> build() async {
    final p = await SharedPreferences.getInstance();
    return KitchenPrefs(
      staples: p.getStringList(_staples) ?? defaultPantryStaples,
      diet: (p.getStringList(_diet) ?? const []).toSet(),
      autoDeduct: p.getBool(_autoDeduct) ?? true,
      lastServings: p.getInt(_servings) ?? 2,
    );
  }

  Future<void> _save(KitchenPrefs next) async {
    state = AsyncData(next);
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_staples, next.staples);
    await p.setStringList(_diet, next.diet.toList()..sort());
    await p.setBool(_autoDeduct, next.autoDeduct);
    await p.setInt(_servings, next.lastServings);
  }

  Future<KitchenPrefs> _current() async => state.value ?? await future;

  Future<void> setStaples(List<String> staples) async =>
      _save((await _current()).copyWith(staples: staples));

  Future<void> toggleDiet(String flag) async {
    final c = await _current();
    final diet = {...c.diet};
    if (!diet.remove(flag)) diet.add(flag);
    await _save(c.copyWith(diet: diet));
  }

  Future<void> setAutoDeduct(bool on) async =>
      _save((await _current()).copyWith(autoDeduct: on));

  Future<void> setLastServings(int n) async =>
      _save((await _current()).copyWith(lastServings: n));
}

final kitchenPrefsProvider =
    AsyncNotifierProvider<KitchenPrefsNotifier, KitchenPrefs>(
        KitchenPrefsNotifier.new);
