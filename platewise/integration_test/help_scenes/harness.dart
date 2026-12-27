// Harness for the help recordings (CR-10-B): demo data, canned AI answers,
// stand-ins for camera, scanner and image picker, a tap indicator and
// pacing helpers. Used by integration_test/help_scenes_test.dart.
//
// ignore_for_file: avoid_print, invalid_use_of_visible_for_testing_member
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:platewise/core/database/app_database.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/core/services/gemini_service.dart';
import 'package:platewise/core/services/pantry_ai_prompt.dart';
import 'package:platewise/core/services/pantry_ai_service.dart';
import 'package:platewise/core/services/providers.dart';
import 'package:platewise/core/services/recipe_import_service.dart';
import 'package:platewise/features/barcode/barcode_scanner_screen.dart';
import 'package:platewise/features/capture/capture_screen.dart';
import 'package:platewise/l10n/app_localizations.dart';
import 'package:platewise/main.dart';
import 'package:platewise/models/cookbook_ingredient.dart';
import 'package:platewise/models/cookbook_recipe.dart';
import 'package:platewise/models/cookbook_step.dart';
import 'package:platewise/models/pantry_item.dart';

import '../../tool/help_capture/demo_data.dart';
import '../../tool/help_capture/demo_viewfinder.dart';

/// Language of this run: `--dart-define=HELP_LOCALE=de`.
const helpLocale = String.fromEnvironment('HELP_LOCALE', defaultValue: 'en');

/// Optional comma-separated scene filter: `--dart-define=HELP_SCENE=capture`.
const helpSceneFilter = String.fromEnvironment('HELP_SCENE');

/// Ids of the seeded demo rows.
typedef DemoIds = ({int recipeId, int dishId});

/// One running scene: the tester, the strings of its language and helpers.
class Scene {
  final WidgetTester t;
  final Demo d;
  final AppLocalizations l;
  final DemoIds ids;
  final StreamController<String> barcodes;
  Scene._(this.t, this.d, this.l, this.ids, this.barcodes);

  /// Seeds a fresh in-memory database and starts the app at [location].
  static Future<Scene> start(
    WidgetTester t,
    String Function(DemoIds ids) location,
  ) async {
    final d = Demo(helpLocale);
    final dir = Directory.systemTemp.createTempSync('help_scene');
    Future<File> save(String name, Future<Uint8List> bytes) async =>
        File(p.join(dir.path, name))..writeAsBytesSync(await bytes);
    final plate = await save('plate.png', renderDemoPlate());
    final fridge = await save('fridge.png', renderDemoFridge());
    final recipePhoto = await save('shakshuka.png', renderShakshuka());

    SharedPreferences.setMockInitialValues({'privacy_ack': true});
    await AppDatabase.closeAll();
    await AppDatabase.openTestDb();
    final ids = await seedDemo(d, recipePhoto: recipePhoto.path);

    ImagePickerPlatform.instance = _DemoPicker(fridge);
    t.platformDispatcher.localesTestValue = [Locale(helpLocale)];
    final barcodes = StreamController<String>.broadcast();

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue(location(ids)),
          geminiApiKeyProvider.overrideWith((ref) async => 'demo'),
          geminiServiceProvider.overrideWithValue(_DemoGemini(d)),
          recipeImportServiceProvider.overrideWith(
            (ref) => _DemoImport(
              d,
              reference: ref.watch(nutritionReferenceServiceProvider),
              images: ref.watch(imageServiceProvider),
            ),
          ),
          pantryAiServiceProvider.overrideWith(
            (ref) => _DemoPantryAi(d, ref.watch(recipeImportServiceProvider)),
          ),
          cameraOverrideProvider.overrideWithValue(
            CameraOverride(
              viewfinder: const DemoViewfinder(),
              takePicture: () async => plate,
            ),
          ),
          scannerOverrideProvider.overrideWithValue(
            ScannerOverride(
              view: const DemoCartonView(),
              codes: barcodes.stream,
            ),
          ),
        ],
        child: const TapIndicator(child: PlatewiseApp()),
      ),
    );
    final scene = Scene._(
      t,
      d,
      lookupAppLocalizations(Locale(helpLocale)),
      ids,
      barcodes,
    );
    await scene.pause(1200);
    return scene;
  }

  /// Lets real time pass while frames keep drawing.
  Future<void> pause([int ms = 700]) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 16));
    }
  }

  /// Waits until [finder] shows, for steps that take a moment (canned AI).
  Future<void> waitFor(Finder finder, {int timeoutMs = 10000}) async {
    final end = DateTime.now().add(Duration(milliseconds: timeoutMs));
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        throw TestFailure('Timed out waiting for $finder');
      }
      await pause(100);
    }
  }

  /// Scrolls the page down until [finder] is built: list items outside the
  /// viewport are not, so plain finders miss them.
  Future<void> reveal(Finder finder) async {
    if (finder.evaluate().isNotEmpty) return;
    await t.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await pause(400);
  }

  Future<void> tap(Finder finder, {int before = 500, int after = 900}) async {
    await waitFor(finder);
    await t.ensureVisible(finder.first);
    await pause(before);
    await t.tap(finder.first);
    await pause(after);
  }

  Future<void> longPress(Finder finder) async {
    await waitFor(finder);
    await pause(500);
    await t.longPress(finder.first);
    await pause(900);
  }

  /// Types [text] a few characters at a time, so viewers see it appear.
  Future<void> type(Finder field, String text) async {
    await tap(field, after: 300);
    for (var i = 1; i <= text.length; i += 3) {
      await t.enterText(
        field.first,
        text.substring(0, i.clamp(0, text.length)),
      );
      await pause(70);
    }
    await t.enterText(field.first, text);
    await pause(600);
  }

  Future<void> scroll(Finder scrollable, double dy) async {
    await t.fling(scrollable.first, Offset(0, -dy), 900);
    await pause(900);
  }
}

/// Defines a recorded scene. The host script (tool/help_capture/capture.py)
/// records from HELP_SCENE_START to HELP_SCENE_END.
void scene(
  String name,
  String Function(DemoIds ids) location,
  Future<void> Function(Scene s) body,
) {
  final skip =
      helpSceneFilter.isNotEmpty && !helpSceneFilter.split(',').contains(name);
  testWidgets('help scene $name', skip: skip, (t) async {
    final s = await Scene.start(t, location);
    print('HELP_SCENE_START $name');
    await s.pause(1500);
    await body(s);
    await s.pause(1500);
    print('HELP_SCENE_END $name');
    // Hold the last frame while the host stops recording.
    await s.pause(1500);
    await s.barcodes.close();
  });
}

/// Draws a fading circle wherever a pointer goes down. Test taps are
/// synthesised inside Flutter, so Android's "show touches" can't see them.
class TapIndicator extends StatefulWidget {
  final Widget child;
  const TapIndicator({super.key, required this.child});

  @override
  State<TapIndicator> createState() => _TapIndicatorState();
}

class _TapIndicatorState extends State<TapIndicator>
    with TickerProviderStateMixin {
  final _taps = <(Offset, AnimationController)>[];

  void _down(PointerDownEvent e) {
    final c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    setState(() => _taps.add((e.position, c)));
    c.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _taps.removeWhere((t) => t.$2 == c));
      c.dispose();
    });
  }

  @override
  void dispose() {
    for (final t in _taps) {
      t.$2.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          widget.child,
          for (final (pos, c) in _taps)
            AnimatedBuilder(
              animation: c,
              builder: (_, _) => Positioned(
                left: pos.dx - 28,
                top: pos.dy - 28,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 1 - c.value,
                    child: Transform.scale(
                      scale: 0.6 + c.value * 0.6,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.45),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

// ── Canned AI and picker ─────────────────────────────────────────────────────

class _DemoGemini extends GeminiService {
  final Demo d;
  _DemoGemini(this.d) : super(apiKey: 'demo');

  @override
  Future<GeminiAnalysisResult> analyzeImage({
    required Uint8List imageBytes,
    required String utensil,
    required double utensilLengthCm,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    final a = demoAnalysis(d);
    return GeminiAnalysisResult(
      utensilDetected: a.utensilDetected,
      scaleConfidence: a.scaleConfidence,
      items: a.items,
      totalKcal: a.totalKcal,
    );
  }
}

class _DemoImport extends RecipeImportService {
  final Demo d;
  _DemoImport(this.d, {required super.reference, required super.images})
    : super(apiKey: 'demo');

  @override
  Future<CookbookRecipe> fromUrl(
    String url, {
    required String languageCode,
    bool kitchenMeasures = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    final now = DateTime.now();
    return CookbookRecipe(
      name: d.t('Lemon chickpea salad', 'Zitronen-Kichererbsen-Salat'),
      description: d.t(
        'A quick salad for lunch boxes.',
        'Ein schneller Salat für die Mittagsbox.',
      ),
      servings: 2,
      prepMin: 15,
      sourceUrl: url,
      sourceKind: RecipeSourceKind.url,
      createdAt: now,
      updatedAt: now,
      ingredients: [
        CookbookIngredient(
          name: d.t('Chickpeas, cooked', 'Kichererbsen, gekocht'),
          grams: 400,
          kcalPer100g: 139,
          source: 'usda',
        ),
        CookbookIngredient(
          name: d.t('Cucumber', 'Gurke'),
          grams: 200,
          kcalPer100g: 15,
          source: 'usda',
        ),
        CookbookIngredient(
          name: d.t('Cherry tomatoes', 'Kirschtomaten'),
          grams: 200,
          kcalPer100g: 18,
          source: 'usda',
        ),
        CookbookIngredient(
          name: d.t('Lemon dressing', 'Zitronendressing'),
          grams: 40,
          kcalPer100g: 450,
          source: 'ai_estimate',
        ),
        CookbookIngredient(
          name: d.t('Parsley', 'Petersilie'),
          grams: 15,
          kcalPer100g: 36,
          source: 'usda',
        ),
      ],
      steps: [
        CookbookStep(
          sortOrder: 0,
          text: d.t(
            'Chop the cucumber, tomatoes and parsley.',
            'Gurke, Tomaten und Petersilie klein schneiden.',
          ),
        ),
        CookbookStep(
          sortOrder: 1,
          text: d.t(
            'Mix with the chickpeas and the dressing.',
            'Mit den Kichererbsen und dem Dressing mischen.',
          ),
        ),
      ],
    );
  }
}

class _DemoPantryAi extends PantryAiService {
  final Demo d;
  _DemoPantryAi(this.d, super.import);

  @override
  Future<List<ScannedPantryItem>> scan(
    List<File> photos, {
    required String languageCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 2500));
    ScannedPantryItem item(
      String en,
      String de,
      double? g, {
      PantryLocation loc = PantryLocation.fridge,
    }) => ScannedPantryItem(
      name: d.t(en, de),
      nameEn: en,
      grams: g,
      location: loc,
      confidence: 'high',
    );
    return [
      item('Eggs', 'Eier', 300), // already in the demo fridge
      item('Butter', 'Butter', 250),
      item('Carrots', 'Karotten', 500),
      item('Cucumber', 'Gurke', 350),
      item('Apples', 'Äpfel', 600),
      item('Milk', 'Milch', 1000),
    ];
  }
}

/// Returns the demo fridge photo for any picker call.
class _DemoPicker extends ImagePickerPlatform {
  final File photo;
  _DemoPicker(this.photo);

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(photo.path);

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async => [XFile(photo.path)];
}
