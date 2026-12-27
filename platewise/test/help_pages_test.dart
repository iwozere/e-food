import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/providers.dart';
import 'package:platewise/features/help/help_screen.dart';
import 'package:platewise/features/help/help_section.dart';
import 'package:platewise/main.dart';

// CR-10-A: the bundled help pages and the app must agree.

const languages = ['en', 'de'];

/// Both languages together; see CR-10 B.4.
const mediaBudgetBytes = 10 * 1024 * 1024;

String page(String lang) => File('help/$lang/index.html').readAsStringSync();

List<String> sectionIds(String html) => RegExp(
  r'<section id="([a-z-]+)"',
).allMatches(html).map((m) => m[1]!).toList();

void main() {
  group('pages', () {
    test('every HelpSection exists in both languages', () {
      for (final lang in languages) {
        final ids = sectionIds(page(lang));
        for (final s in HelpSection.values) {
          expect(ids, contains(s.name), reason: '$lang is missing #${s.name}');
        }
      }
    });

    test('both languages have the same sections in the same order', () {
      expect(sectionIds(page('de')), sectionIds(page('en')));
      expect(sectionIds(page('en')), HelpSection.values.map((s) => s.name));
    });

    test('in-page links point at existing sections', () {
      for (final lang in languages) {
        final html = page(lang);
        final ids = sectionIds(html).toSet();
        for (final m in RegExp(r'href="#([a-z-]+)"').allMatches(html)) {
          expect(ids, contains(m[1]), reason: '$lang links to #${m[1]}');
        }
      }
    });

    test('referenced files exist and images are complete', () {
      for (final lang in languages) {
        final html = page(lang);
        for (final m in RegExp(
          r'(?:src|href|data-poster)="([^"#:]+)"',
        ).allMatches(html)) {
          final file = p.normalize(p.join('help', lang, m[1]!));
          expect(
            File(file).existsSync(),
            isTrue,
            reason: '$lang references missing $file',
          );
        }
        for (final img in RegExp(r'<img\b[^>]*>').allMatches(html)) {
          final tag = img[0]!;
          for (final attr in ['alt="', 'width="', 'height="']) {
            expect(tag, contains(attr), reason: '$lang: $tag lacks $attr');
          }
        }
      }
    });

    test('pages load nothing from the network', () {
      for (final lang in languages) {
        expect(page(lang), isNot(matches(RegExp(r'(src|href)="//'))));
        expect(
          page(lang),
          isNot(matches(RegExp(r'<(script|link|img)\b[^>]*https?://'))),
        );
      }
    });

    test('media stays within the size budget', () {
      final dir = Directory('help/media');
      final total = dir.existsSync()
          ? dir
                .listSync(recursive: true)
                .whereType<File>()
                .fold<int>(0, (sum, f) => sum + f.lengthSync())
          : 0;
      expect(total, lessThan(mediaBudgetBytes));
    });

    test('every page directory is bundled as an asset', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final dir in [
        ...languages.map((l) => 'help/$l/'),
        'help/assets/',
        ...languages.map((l) => 'help/media/$l/'),
      ]) {
        expect(pubspec, contains('- $dir'));
      }
    });
  });

  group('links from the app', () {
    test('language and URLs', () {
      expect(helpLanguage(const Locale('de')), 'de');
      expect(helpLanguage(const Locale('fr')), 'en');
      expect(helpAssetPath('de'), 'help/de/index.html');
      expect(
        helpWebUrl('en', HelpSection.fridge).toString(),
        'https://iwozere.github.io/e-food/en/index.html#fridge',
      );
    });
  });

  group('screens', () {
    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({'privacy_ack': true});
      await AppDatabase.openTestDb();
    });

    tearDown(AppDatabase.closeAll);

    // Fixed pumps: database reads need real time and spinners never settle.
    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await t.pump(const Duration(milliseconds: 400));
      }
    }

    Future<void> pumpApp(WidgetTester t, String location) async {
      // Settings shows storage use; point path_provider at a temp folder.
      final docs = Directory.systemTemp.createTempSync('help_docs').path;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => docs,
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue(location),
            geminiApiKeyProvider.overrideWith((ref) async => null),
            // No platform WebView in widget tests: show what would load.
            helpViewBuilderProvider.overrideWithValue(
              (asset, section) => Text('$asset#${section?.name}'),
            ),
          ],
          child: const PlatewiseApp(),
        ),
      );
      await settle(t);
    }

    testWidgets('the Kitchen help button follows the selected tab', (t) async {
      await pumpApp(t, '/kitchen?tab=fridge');
      await t.tap(find.byIcon(Icons.help_outline));
      await settle(t);
      expect(find.text('help/en/index.html#fridge'), findsOneWidget);

      await t.pageBack();
      await settle(t);
      await t.tap(find.text('Recipes'));
      await settle(t);
      await t.tap(find.byIcon(Icons.help_outline));
      await settle(t);
      expect(find.text('help/en/index.html#cookbook'), findsOneWidget);
    });

    testWidgets('Settings opens help at the top and at its own topic', (
      t,
    ) async {
      await pumpApp(t, '/settings');
      await t.tap(find.text('Help'));
      await settle(t);
      expect(find.text('help/en/index.html#null'), findsOneWidget);

      await t.pageBack();
      await settle(t);
      await t.tap(find.byTooltip('Help for this screen'));
      await settle(t);
      expect(find.text('help/en/index.html#settings'), findsOneWidget);
    });

    testWidgets('an unknown section opens the top of the page', (t) async {
      await pumpApp(t, '/settings');
      final router = GoRouter.of(t.element(find.byType(Scaffold).first));
      router.push('/help?section=nope');
      await settle(t);
      expect(find.byType(HelpScreen), findsOneWidget);
      expect(find.text('help/en/index.html#null'), findsOneWidget);
    });
  });
}
