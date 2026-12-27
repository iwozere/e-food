// Renders the still screenshots for the help pages (CR-10-A) from the real
// app with made-up demo data, in English and German:
//
//   flutter test tool/help_capture/stills_test.dart
//
// Writes help/media/<lang>/<name>.png. Not part of the normal test run.
//
// It lives outside test/ so CI doesn't run it, which is why the analyzer needs
// telling that the test-only database and prefs helpers are fine here.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/providers.dart';
import 'package:platewise/features/capture/capture_screen.dart';
import 'package:platewise/features/settings/settings_screen.dart';
import 'package:platewise/features/settings/units_settings_section.dart';
import 'package:platewise/main.dart';

import 'demo_data.dart';
import 'demo_viewfinder.dart';

/// Phone size in logical pixels; the PNGs are 1.5× (540 × 1170).
const _size = Size(360, 780);
const _pixelRatio = 1.5;

final _shotKey = GlobalKey();

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) throw StateError('Run with flutter test (FLUTTER_ROOT).');
  final dir = p.join(root, 'bin', 'cache', 'artifacts', 'material_fonts');
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File(p.join(dir, f)).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
    'roboto-italic.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting();
    await _loadFonts();
  });

  for (final lang in ['en', 'de']) {
    final d = Demo(lang);
    final out = Directory('help/media/$lang')..createSync(recursive: true);

    testWidgets('help stills ($lang)', (t) async {
      t.view.physicalSize = _size * 3;
      t.view.devicePixelRatio = 3;
      t.platformDispatcher.localesTestValue = [Locale(lang)];
      // flutter_test draws outlines instead of shadows by default.
      debugDisableShadows = false;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearLocalesTestValue);

      SharedPreferences.setMockInitialValues({'privacy_ack': true});
      // Settings shows storage use; point path_provider at a temp folder.
      final docs = Directory.systemTemp.createTempSync('help_docs').path;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => docs,
      );
      // Real I/O must run outside the test's fake clock.
      final ids = (await t.runAsync(() async {
        await AppDatabase.openTestDb();
        final photo = File(
          p.join(
            Directory.systemTemp.createTempSync('help_stills').path,
            'shakshuka.png',
          ),
        )..writeAsBytesSync(await renderShakshuka());
        return seedDemo(d, recipePhoto: photo.path);
      }))!;
      addTearDown(() => t.runAsync(AppDatabase.closeAll));
      final recipeId = ids.recipeId;

      await t.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/'),
            geminiApiKeyProvider.overrideWith((ref) async => null),
            cameraOverrideProvider.overrideWithValue(
              const CameraOverride(viewfinder: DemoViewfinder()),
            ),
          ],
          child: RepaintBoundary(key: _shotKey, child: const PlatewiseApp()),
        ),
      );

      Future<void> settle() async {
        // Let database reads and image errors finish, then draw.
        // Fixed pumps rather than pumpAndSettle: a spinner never settles.
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await t.pump(const Duration(milliseconds: 200));
        }
      }

      Future<void> shot(String name) async {
        // ignore: avoid_print
        print('[$lang] $name');
        await settle();
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byKey(_shotKey),
        );
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: _pixelRatio);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            p.join(out.path, '$name.png'),
          ).writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      GoRouter router() => GoRouter.of(t.element(find.byType(Scaffold).last));

      Future<void> open(
        String location, {
        Object? extra,
        bool replace = true,
      }) async {
        if (replace) {
          router().go(location, extra: extra);
        } else {
          router().push(location, extra: extra);
        }
        await settle();
      }

      // Screens with an interaction are clips (integration_test/
      // help_scenes_test.dart); these are the ones that are only looked at.
      router().push('/results', extra: demoAnalysis(d));
      await shot('results');

      await open('/cookbook/$recipeId');
      await shot('recipe');

      await open('/kitchen?tab=fridge');
      await shot('fridge');

      await open('/insights');
      await shot('insights');

      await open('/settings');
      await shot('settings');

      final settingsList = find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await t.scrollUntilVisible(
        find.byType(UnitsSettingsSection),
        200,
        scrollable: settingsList,
      );
      await t.ensureVisible(find.byType(UnitsSettingsSection));
      await settle();
      await shot('units');

      debugDisableShadows = true;
    });
  }
}
