import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:platewise/core/services/app_version.dart';
import 'package:platewise/features/settings/data_sources_screen.dart';
import 'package:platewise/l10n/app_localizations.dart';

// CR-11-D/F: every database gets its credit and licence, and the screen shows
// the build.
void main() {
  Future<void> pump(WidgetTester t, String lang) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [
        blsMetaProvider.overrideWith((ref) async => {
              'source_version': '4.0',
              'citation': 'Max Rubner-Institut (2025): '
                  'Bundeslebensmittelschlüssel (BLS), Version 4.0.',
              'doi': '10.25826/test',
            }),
        appVersionProvider.overrideWith((ref) async => const AppVersionInfo(
            version: '1.1.0', buildNumber: '2', blsVersion: '4.0')),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DataSourcesScreen(),
      ),
    ));
    await t.pumpAndSettle();
  }

  for (final lang in ['en', 'de']) {
    testWidgets('credits, licences and version ($lang)', (t) async {
      await pump(t, lang);
      for (final title in [
        'Bundeslebensmittelschlüssel (BLS) 4.0',
        'USDA FoodData Central (SR Legacy)',
        'Schweizer Nährwertdatenbank',
        'Open Food Facts',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(
          find.textContaining('Max Rubner-Institut (2025)', findRichText: true),
          findsOneWidget);
      expect(find.textContaining('DOI: 10.25826/test', findRichText: true),
          findsOneWidget);
      for (final licence in [
        'CC BY 4.0',
        'CC0 1.0',
        'opendata.swiss BY',
        'ODbL 1.0'
      ]) {
        expect(find.text(licence), findsOneWidget, reason: licence);
      }
      expect(find.text('Platewise 1.1.0 (2) · BLS 4.0'), findsOneWidget);
    });
  }
}
