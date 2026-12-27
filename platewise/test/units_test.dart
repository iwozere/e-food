import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:platewise/core/units/unit_prefs_provider.dart';
import 'package:platewise/core/units/units.dart';
import 'package:platewise/features/settings/units_settings_section.dart';
import 'package:platewise/l10n/app_localizations.dart';

const metric = UnitPrefs();
const imperial = UnitPrefs(weight: WeightUnit.imperial, energy: EnergyUnit.kj);

void main() {
  group('UnitPrefs', () {
    test('length follows weight unless chosen', () {
      expect(metric.length, LengthUnit.cm);
      expect(imperial.length, LengthUnit.inch);
      expect(
        imperial.copyWith(lengthChoice: LengthUnit.cm).length,
        LengthUnit.cm,
      );
      expect(
        imperial
            .copyWith(lengthChoice: LengthUnit.cm)
            .copyWith(lengthChoice: null)
            .length,
        LengthUnit.inch,
      );
    });

    test('stored values round-trip; unknown ones fall back', () {
      const p = UnitPrefs(
        weight: WeightUnit.imperial,
        energy: EnergyUnit.kj,
        lengthChoice: LengthUnit.cm,
        kitchenMeasures: true,
      );
      final s = p.toStored();
      expect(s, {
        'unit_weight': 'imperial',
        'unit_energy': 'kj',
        'unit_length': 'cm',
        'unit_kitchen_measures': 'on',
      });
      expect(
        UnitPrefs.fromStored(
          weight: s['unit_weight'],
          energy: s['unit_energy'],
          length: s['unit_length'],
          kitchenMeasures: s['unit_kitchen_measures'],
        ),
        p,
      );
      expect(UnitPrefs.fromStored(weight: 'stone', energy: 'cal'), metric);
    });
  });

  group('UnitFormatter', () {
    final m = UnitFormatter(metric);
    final i = UnitFormatter(imperial);
    final de = UnitFormatter(metric, locale: 'de');

    test('metric weights', () {
      expect(m.weight(350), '350 g');
      expect(m.weight(349.6), '350 g');
      expect(m.weight(2.5), '2.5 g');
      expect(m.weight(1234), '1.2 kg');
      expect(m.weight(2000), '2 kg');
      expect(m.weight(1250, style: WeightStyle.editor), '1250 g');
      expect(m.weightValue(12.25), '12.3');
      expect(de.weight(1234), '1,2 kg');
      expect(de.weightValue(12.5), '12,5');
    });

    test('imperial weights', () {
      expect(i.weight(350), '12.3 oz');
      expect(i.weight(567), '1 lb 4 oz');
      expect(i.weight(453.6), '1 lb');
      expect(i.weight(907), '2 lb'); // 31.99 oz rounds up to a whole pound
      expect(i.weight(567, style: WeightStyle.editor), '20.0 oz');
      expect(i.weightUnit, 'oz');
    });

    test('energy in kcal and kJ', () {
      expect(m.energy(512), '512 kcal');
      expect(i.energy(512), '2142 kJ');
      expect(i.toEnergyField(512.4), 2144);
      expect(i.fromEnergyField(4184), closeTo(1000, 1e-9));
    });

    test('energy density per 100 g or per oz', () {
      expect(m.energyDensity(512), '512 kcal/100 g');
      expect(
        UnitFormatter(
          const UnitPrefs(weight: WeightUnit.imperial),
        ).energyDensity(512),
        '145 kcal/oz',
      );
      expect(
        UnitFormatter(
          const UnitPrefs(weight: WeightUnit.imperial),
        ).energyDensity(23),
        '6.5 kcal/oz',
      );
      expect(
        UnitFormatter(
          const UnitPrefs(energy: EnergyUnit.kj),
        ).energyDensity(512),
        '2142 kJ/100 g',
      );
      expect(i.densityUnit, 'kJ/oz');
    });

    test('lengths', () {
      expect(m.length(18.5), '18.5 cm');
      expect(i.length(18.5), '7.3 in');
      expect(de.length(18.5), '18,5 cm');
    });

    test('preview line from the spec', () {
      expect('${m.weight(350)} · ${m.energy(512)}', '350 g · 512 kcal');
      expect('${i.weight(350)} · ${i.energy(512)}', '12.3 oz · 2142 kJ');
    });
  });

  group('UnitParser', () {
    const pm = UnitParser(metric);
    const pi = UnitParser(imperial);

    test('numbers accept either decimal separator', () {
      expect(UnitParser.number('12,5'), 12.5);
      expect(UnitParser.number(' 12.5 '), 12.5);
      expect(UnitParser.number('.5'), 0.5);
      expect(UnitParser.number('3.'), 3);
      expect(UnitParser.number('1.2.3'), isNull);
      expect(UnitParser.number('-4'), isNull);
      expect(UnitParser.number(''), isNull);
    });

    test('weights: bare numbers use the field unit, explicit units win', () {
      expect(pm.weight('350'), 350);
      expect(pm.weight('1,2 kg'), 1200);
      expect(pm.weight('20oz'), closeTo(567, 0.01));
      expect(pi.weight('20'), closeTo(567, 0.01));
      expect(pi.weight('1 lb 4 oz'), closeTo(567, 0.01));
      expect(pi.weight('1lb4oz'), closeTo(567, 0.01));
      expect(pi.weight('350 g'), 350);
      expect(pm.weight('12 stone'), isNull);
      expect(pm.weight('abc'), isNull);
      expect(pm.weight(''), isNull);
    });

    test('energy, density and length', () {
      expect(pm.energy('512'), 512);
      expect(pi.energy('2142'), closeTo(512, 0.1));
      expect(pm.energy('2142 kJ'), closeTo(512, 0.1));
      expect(pi.energy('512 kcal'), 512);
      expect(pm.energyDensity('512'), 512);
      expect(
        const UnitParser(
          UnitPrefs(weight: WeightUnit.imperial),
        ).energyDensity('145'),
        closeTo(511.5, 0.1),
      );
      expect(pm.length('18,5'), 18.5);
      expect(pi.length('7.3'), closeTo(18.542, 1e-9));
      expect(pm.length('7 in'), closeTo(17.78, 1e-9));
      expect(pm.length('7 ft'), isNull);
    });
  });

  group('round trip: parse(format(x)) ≈ x within display precision', () {
    final rng = Random(42);
    final settings = [
      for (final w in WeightUnit.values)
        for (final e in EnergyUnit.values)
          for (final loc in ['en', 'de'])
            (UnitPrefs(weight: w, energy: e), loc),
    ];

    test('weights, energies, densities and lengths', () {
      for (final (prefs, loc) in settings) {
        final f = UnitFormatter(prefs, locale: loc);
        final p = UnitParser(prefs);
        for (var n = 0; n < 500; n++) {
          final g = rng.nextDouble() * 3000;
          // Editors: 0.1 g, or 0.1 oz (≈ 2.8 g / 2).
          final gTol = prefs.weight == WeightUnit.metric ? 0.05 : 1.42;
          expect(
            p.weight(f.weightValue(g)),
            closeTo(g, gTol + 1e-9),
            reason: '$prefs $loc ${f.weightValue(g)}',
          );
          // Compact labels round further but still parse back.
          final compactTol = prefs.weight == WeightUnit.metric
              ? (g >= 1000 ? 50 : 0.5)
              : (g >= 16 * UnitFactors.gramsPerOunce ? 14.2 : 1.42);
          expect(
            p.weight(f.weight(g)),
            closeTo(g, compactTol + 1e-9),
            reason: '$prefs $loc ${f.weight(g)}',
          );

          final kcal = rng.nextDouble() * 4000;
          final eTol = prefs.energy == EnergyUnit.kcal ? 0.5 : 0.5 / 4.184;
          expect(p.energy(f.energyValue(kcal)), closeTo(kcal, eTol + 1e-9));
          expect(p.energy(f.energy(kcal)), closeTo(kcal, eTol + 1e-9));

          final density = rng.nextDouble() * 900;
          final field = f.toDensityField(density);
          final step = field.abs() < 10 ? 0.05 : 0.5;
          expect(
            p.energyDensity(f.densityValue(density)),
            closeTo(density, f.fromDensityField(step) + 1e-9),
          );

          final cm = rng.nextDouble() * 40;
          expect(
            p.length(f.lengthValue(cm)),
            closeTo(cm, f.fromLengthField(0.05) + 1e-9),
          );
        }
      }
    });

    test('a value written by a field and saved unchanged does not drift', () {
      for (final (prefs, loc) in settings) {
        final f = UnitFormatter(prefs, locale: loc);
        final p = UnitParser(prefs);
        for (var n = 0; n < 200; n++) {
          final once = p.weight(f.weightValue(rng.nextDouble() * 3000))!;
          final twice = p.weight(f.weightValue(once))!;
          expect(twice, closeTo(once, 1e-9));
        }
      }
    });
  });

  group('Settings › Units', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('switching units updates the preview and is stored', (t) async {
      await t.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: UnitsSettingsSection()),
          ),
        ),
      );
      await t.pumpAndSettle();
      Text preview() => t.widget(find.byKey(const ValueKey('unitPreview')));
      expect(preview().data, 'Example: 350 g · 512 kcal · 18.5 cm');

      await t.tap(find.text('oz / lb'));
      await t.pumpAndSettle();
      expect(preview().data, 'Example: 12.3 oz · 512 kcal · 7.3 in');
      await t.tap(find.text('kJ'));
      await t.tap(find.text('cm'));
      await t.pumpAndSettle();
      expect(preview().data, 'Example: 12.3 oz · 2142 kJ · 18.5 cm');

      final stored = await t.runAsync(loadUnitPrefs);
      expect(
        stored,
        const UnitPrefs(
          weight: WeightUnit.imperial,
          energy: EnergyUnit.kj,
          lengthChoice: LengthUnit.cm,
        ),
      );
    });

    test('the notifier loads stored units without an override', () async {
      SharedPreferences.setMockInitialValues({'unit_energy': 'kj'});
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(unitPrefsProvider), metric);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(unitPrefsProvider).energy, EnergyUnit.kj);
    });
  });
}
