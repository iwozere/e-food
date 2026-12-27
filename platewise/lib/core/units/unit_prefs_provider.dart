import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'units.dart';

/// Reads Settings → Units from SharedPreferences.
Future<UnitPrefs> loadUnitPrefs() async {
  final p = await SharedPreferences.getInstance();
  return UnitPrefs.fromStored(
    weight: p.getString(UnitPrefs.weightKey),
    energy: p.getString(UnitPrefs.energyKey),
    length: p.getString(UnitPrefs.lengthKey),
    kitchenMeasures: p.getString(UnitPrefs.kitchenKey),
  );
}

/// Units read before the first frame (see `main`), so nothing is drawn in the
/// wrong units first. Without an override the notifier loads them itself.
final initialUnitPrefsProvider = Provider<UnitPrefs?>((ref) => null);

class UnitPrefsNotifier extends Notifier<UnitPrefs> {
  @override
  UnitPrefs build() {
    final initial = ref.watch(initialUnitPrefsProvider);
    if (initial != null) return initial;
    loadUnitPrefs().then((stored) {
      if (ref.mounted && stored != state) state = stored;
    });
    return const UnitPrefs();
  }

  /// Applies [change] to the current units, so quick successive changes
  /// don't overwrite each other.
  Future<void> update(UnitPrefs Function(UnitPrefs current) change) =>
      set(change(state));

  Future<void> set(UnitPrefs next) async {
    state = next;
    final p = await SharedPreferences.getInstance();
    for (final MapEntry(:key, :value) in next.toStored().entries) {
      value == null ? await p.remove(key) : await p.setString(key, value);
    }
  }
}

final unitPrefsProvider = NotifierProvider<UnitPrefsNotifier, UnitPrefs>(
  UnitPrefsNotifier.new,
);
