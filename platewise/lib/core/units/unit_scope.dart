import 'package:material_ui/material_ui.dart';

import 'units.dart';

/// Makes the unit settings available to every widget below the app, so plain
/// widgets can format values with `context.units`.
class UnitScope extends InheritedWidget {
  final UnitPrefs prefs;
  const UnitScope({super.key, required this.prefs, required super.child});

  @override
  bool updateShouldNotify(UnitScope oldWidget) => prefs != oldWidget.prefs;
}

extension UnitContext on BuildContext {
  UnitPrefs get unitPrefs =>
      dependOnInheritedWidgetOfExactType<UnitScope>()?.prefs ??
      const UnitPrefs();

  /// Formats values in the user's units and the app's locale.
  UnitFormatter get units => UnitFormatter(
    unitPrefs,
    locale: Localizations.maybeLocaleOf(this)?.toLanguageTag() ?? 'en',
  );

  /// Reads typed values back into grams, kcal and cm.
  UnitParser get unitParser => UnitParser(unitPrefs);
}

/// For editors holding text fields: [units] is ready from the first build,
/// and [fillUnitFields] runs then and whenever the unit settings or locale
/// change, so fields can be (re)written from the canonical values the editor
/// keeps. Fields are parsed only when the user edits them, so opening and
/// saving never drifts a value.
mixin UnitFields<T extends StatefulWidget> on State<T> {
  UnitFormatter? _units;

  UnitFormatter get units => _units!;

  /// Write the unit-dependent fields from canonical values. [first] is true
  /// on the first call, for fields that are only set once.
  void fillUnitFields(UnitFormatter units, {required bool first});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.units;
    final previous = _units;
    if (previous != null &&
        previous.prefs == next.prefs &&
        previous.locale == next.locale) {
      return;
    }
    _units = next;
    fillUnitFields(next, first: previous == null);
  }
}
