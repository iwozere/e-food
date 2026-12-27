import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/units/unit_prefs_provider.dart';
import '../../core/units/units.dart';
import '../../l10n/app_localizations.dart';

/// Settings → Units (CR-08-A): how values are shown and typed. Stored values
/// stay in grams, kcal and cm.
class UnitsSettingsSection extends ConsumerWidget {
  const UnitsSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final prefs = ref.watch(unitPrefsProvider);
    final notifier = ref.read(unitPrefsProvider.notifier);
    final f = UnitFormatter(
      prefs,
      locale: Localizations.localeOf(context).toLanguageTag(),
    );

    Widget row<T>(
      String label,
      T selected,
      Map<T, String> options,
      ValueChanged<T> onChanged,
    ) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          SegmentedButton<T>(
            segments: [
              for (final MapEntry(:key, :value) in options.entries)
                ButtonSegment(value: key, label: Text(value)),
            ],
            selected: {selected},
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            onSelectionChanged: (s) => onChanged(s.first),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            l.settingsSectionUnits.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.subtle,
              letterSpacing: 1,
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row(l.settingsUnitWeight, prefs.weight, const {
                  WeightUnit.metric: 'g / kg',
                  WeightUnit.imperial: 'oz / lb',
                }, (v) => notifier.update((p) => p.copyWith(weight: v))),
                row(l.settingsUnitEnergy, prefs.energy, const {
                  EnergyUnit.kcal: 'kcal',
                  EnergyUnit.kj: 'kJ',
                }, (v) => notifier.update((p) => p.copyWith(energy: v))),
                row(l.settingsUnitLength, prefs.length, const {
                  LengthUnit.cm: 'cm',
                  LengthUnit.inch: 'in',
                }, (v) => notifier.update((p) => p.copyWith(lengthChoice: v))),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.settingsKitchenMeasures),
                  subtitle: Text(l.settingsKitchenMeasuresHint),
                  value: prefs.kitchenMeasures,
                  onChanged: (v) =>
                      notifier.update((p) => p.copyWith(kitchenMeasures: v)),
                ),
                Text(
                  l.settingsUnitPreview(
                    '${f.weight(350)} · ${f.energy(512)} · ${f.length(18.5)}',
                  ),
                  key: const ValueKey('unitPreview'),
                  style: const TextStyle(fontSize: 12, color: AppColors.subtle),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
