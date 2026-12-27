import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/providers.dart';
import '../../features/barcode/barcode_meal_builder_screen.dart';
import '../../features/barcode/barcode_result_screen.dart';
import '../../features/barcode/barcode_scanner_screen.dart';
import '../../features/capture/capture_screen.dart';
import '../../features/fridge/fridge_add_screen.dart';
import '../../features/fridge/fridge_barcode_scan.dart';
import '../../features/fridge/fridge_cook_screen.dart';
import '../../features/fridge/fridge_scan_photo_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/help/help_section.dart';
import '../../features/history/history_screen.dart';
import '../../features/history/meal_detail_screen.dart';
import '../../features/history/meal_edit_screen.dart';
import '../../features/dishes/dish_detail_screen.dart';
import '../../features/dishes/dish_editor_screen.dart';
import '../../features/cookmode/cook_mode_screen.dart';
import '../../features/cookbook/cookbook_detail_screen.dart';
import '../../features/cookbook/cookbook_editor_screen.dart';
import '../../features/cookbook/recipe_import_screen.dart';
import '../../features/kitchen/kitchen_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/results/results_screen.dart';
import '../../features/settings/data_sources_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../models/analysis_result.dart';
import '../../models/meal.dart';
import '../../models/cookbook_ingredient.dart';
import '../../models/cookbook_recipe.dart';
import '../../models/cooked_dish.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

// Scoped provider used by _MealEditLoader; family keeps it per-id.
final _editMealProvider =
    FutureProvider.autoDispose.family<Meal?, int>((ref, id) {
  return ref.read(mealsRepositoryProvider).getMeal(id);
});

// Scoped provider used by _DishEditorLoader; family keeps it per-id.
final _editDishProvider =
    FutureProvider.autoDispose.family<CookedDish?, int>((ref, id) {
  return ref.read(dishesRepositoryProvider).getDish(id);
});

/// Where the app opens. Tests override it to start on a screen other than the
/// camera, whose plugin is unavailable there.
final initialLocationProvider = Provider<String>((_) => '/');

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: ref.watch(initialLocationProvider),
    routes: [
      // ── Full-screen routes (no bottom nav) ────────────────────────────────
      GoRoute(
        path: '/results',
        builder: (context, state) {
          final result = state.extra as AnalysisResult;
          return ResultsScreen(result: result);
        },
      ),
      GoRoute(
        path: '/scan',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final pickMode = extra?['pickMode'] as bool? ?? false;
          return BarcodeScannerScreen(pickMode: pickMode);
        },
      ),
      GoRoute(
        path: '/barcode-result',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          final barcode = extra['barcode'] as String;
          final pickMode = extra['pickMode'] as bool? ?? false;
          return BarcodeResultScreen(barcode: barcode, pickMode: pickMode);
        },
      ),
      GoRoute(
        path: '/barcode-meal-builder',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return BarcodeMealBuilderScreen(initialItem: extra);
        },
      ),
      GoRoute(
        path: '/history/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return _MealEditLoader(mealId: id);
        },
      ),
      GoRoute(
        path: '/history/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return MealDetailScreen(mealId: id);
        },
      ),
      // /dishes/new must come before /dishes/:id to avoid id='new'
      GoRoute(
        path: '/dishes/new',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final fromRecipe = extra?['fromRecipe'] as CookbookRecipe?;
          return DishEditorScreen(
            prefill: fromRecipe == null ? extra : null,
            fromRecipe: fromRecipe,
          );
        },
      ),
      GoRoute(
        path: '/dishes/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return _DishEditorLoader(dishId: id);
        },
      ),
      GoRoute(
        path: '/dishes/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          final extra = state.extra as Map<String, dynamic>?;
          return DishDetailScreen(
              dishId: id, logNow: extra?['logNow'] as bool? ?? false);
        },
      ),
      // /cookbook/new and /cookbook/import must come before /cookbook/:id.
      GoRoute(
        path: '/cookbook/new',
        builder: (context, state) => CookbookEditorScreen(
          initial: switch (state.extra) {
            final CookbookRecipe draft => draft,
            final Map<String, dynamic> barcode => _draftFromBarcode(barcode),
            _ => null,
          },
        ),
      ),
      GoRoute(
        path: '/cookbook/import',
        builder: (context, state) => RecipeImportScreen(
            mode: state.extra as ImportMode? ?? ImportMode.url),
      ),
      GoRoute(
        path: '/cookbook/:id/edit',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return _CookbookEditorLoader(recipeId: id);
        },
      ),
      GoRoute(
        // extra: {'recipe': scaled CookbookRecipe, 'fromDishEditor': bool};
        // without it the saved recipe is loaded at its own servings.
        path: '/cookbook/:id/cook',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final recipe = extra?['recipe'] as CookbookRecipe?;
          final fromEditor = extra?['fromDishEditor'] as bool? ?? false;
          return recipe != null
              ? CookModeScreen(recipe: recipe, fromDishEditor: fromEditor)
              : _CookModeLoader(
                  recipeId: int.parse(state.pathParameters['id']!));
        },
      ),
      GoRoute(
        path: '/cookbook/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return CookbookDetailScreen(recipeId: id);
        },
      ),
      // ── Fridge (CR-07) ────────────────────────────────────────────────────
      GoRoute(
        path: '/fridge/add',
        builder: (context, state) => const FridgeAddScreen(),
      ),
      GoRoute(
        path: '/fridge/scan',
        builder: (context, state) => const FridgeBarcodeScan(),
      ),
      GoRoute(
        path: '/fridge/scan-photo',
        builder: (context, state) => const FridgeScanPhotoScreen(),
      ),
      GoRoute(
        // extra: Set<int> of fridge item ids chosen in the list.
        path: '/fridge/cook',
        builder: (context, state) =>
            FridgeCookScreen(onlyIds: state.extra as Set<int>?),
      ),
      GoRoute(
        path: '/settings/sources',
        builder: (context, state) => const DataSourcesScreen(),
      ),
      GoRoute(
        // ?section=<HelpSection name> opens the page at that topic.
        path: '/help',
        builder: (context, state) => HelpScreen(
          section: HelpSection.values
              .asNameMap()[state.uri.queryParameters['section']],
        ),
      ),
      // ── Shell route (bottom nav) ──────────────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _ScaffoldWithNav(shell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const CaptureScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/kitchen',
              builder: (_, state) => KitchenScreen(
                initialTab: KitchenTab.values.firstWhere(
                    (t) => t.name == state.uri.queryParameters['tab'],
                    orElse: () => KitchenTab.recipes),
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/history',
              builder: (_, _) => const HistoryScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/insights',
              builder: (_, _) => const InsightsScreen(),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/settings',
              builder: (_, _) => const SettingsScreen(),
            ),
          ]),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.error}')),
    ),
  );
});

// ── Shell scaffold with bottom navigation bar ─────────────────────────────────

class _ScaffoldWithNav extends StatelessWidget {
  final StatefulNavigationShell shell;
  const _ScaffoldWithNav({required this.shell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(
          i,
          initialLocation: i == shell.currentIndex,
        ),
        backgroundColor: _navBgColor(shell.currentIndex),
        indicatorColor: AppColors.accent.withValues(alpha: 0.25),
        labelTextStyle: _labelStyle(Theme.of(context)),
        destinations: _destinations(AppLocalizations.of(context), shell.currentIndex),
      ),
    );
  }

  /// Material's default label style, 1 sp smaller and without its 0.5
  /// letter spacing, so "Einstellungen" fits on one line at 360 dp.
  WidgetStateProperty<TextStyle> _labelStyle(ThemeData theme) =>
      WidgetStateProperty.resolveWith((states) {
        final base = theme.textTheme.labelMedium!
            .copyWith(fontSize: 11, letterSpacing: 0);
        final colors = theme.colorScheme;
        if (states.contains(WidgetState.disabled)) {
          return base.copyWith(
              color: colors.onSurfaceVariant.withValues(alpha: 0.38));
        }
        return base.copyWith(
            color: states.contains(WidgetState.selected)
                ? colors.onSurface
                : colors.onSurfaceVariant);
      });

  Color _navBgColor(int index) =>
      index == 0 ? Colors.black : AppColors.surface;

  List<NavigationDestination> _destinations(
      AppLocalizations l, int activeIndex) {
    final iconColor = activeIndex == 0 ? Colors.white70 : null;
    return [
      NavigationDestination(
        icon: Icon(Icons.camera_alt_outlined, color: iconColor),
        selectedIcon: Icon(Icons.camera_alt,
            color: activeIndex == 0 ? AppColors.accent : null),
        label: l.navLog,
      ),
      NavigationDestination(
        icon: Icon(Icons.soup_kitchen_outlined, color: iconColor),
        selectedIcon: Icon(Icons.soup_kitchen,
            color: activeIndex == 1 ? AppColors.primary : null),
        label: l.navKitchen,
      ),
      NavigationDestination(
        icon: Icon(Icons.history, color: iconColor),
        selectedIcon: Icon(Icons.history,
            color: activeIndex == 2 ? AppColors.primary : null),
        label: l.navHistory,
      ),
      NavigationDestination(
        icon: Icon(Icons.bar_chart_outlined, color: iconColor),
        selectedIcon: Icon(Icons.bar_chart,
            color: activeIndex == 3 ? AppColors.primary : null),
        label: l.navInsights,
      ),
      NavigationDestination(
        icon: Icon(Icons.settings_outlined, color: iconColor),
        selectedIcon: Icon(Icons.settings,
            color: activeIndex == 4 ? AppColors.primary : null),
        label: l.navSettings,
      ),
    ];
  }
}

// ── Loader for meal edit route ────────────────────────────────────────────────

class _MealEditLoader extends ConsumerWidget {
  final int mealId;
  const _MealEditLoader({required this.mealId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mealAsync = ref.watch(_editMealProvider(mealId));
    return mealAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (meal) => meal == null
          ? const Scaffold(body: Center(child: Text('Meal not found')))
          : MealEditScreen(meal: meal),
    );
  }
}

// ── Loader for dish edit route ──────────────────────────────────────────────

class _DishEditorLoader extends ConsumerWidget {
  final int dishId;
  const _DishEditorLoader({required this.dishId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dishAsync = ref.watch(_editDishProvider(dishId));
    return dishAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (dish) => dish == null
          ? Scaffold(
              body: Center(
                  child: Text(AppLocalizations.of(context).dishDetailNotFound)))
          : DishEditorScreen(existing: dish),
    );
  }
}

// ── Loader for cookbook recipe edit route ─────────────────────────────────────

class _CookbookEditorLoader extends ConsumerWidget {
  final int recipeId;
  const _CookbookEditorLoader({required this.recipeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cookbookRecipeProvider(recipeId));
    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (recipe) => recipe == null
          ? Scaffold(
              body: Center(
                  child: Text(AppLocalizations.of(context).cookbookNotFound)))
          : CookbookEditorScreen(initial: recipe),
    );
  }
}

class _CookModeLoader extends ConsumerWidget {
  final int recipeId;
  const _CookModeLoader({required this.recipeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(cookbookRecipeProvider(recipeId));
    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (recipe) => recipe == null
          ? Scaffold(
              body: Center(
                  child: Text(AppLocalizations.of(context).cookbookNotFound)))
          : CookModeScreen(recipe: recipe),
    );
  }
}

/// A new-recipe draft holding the product from the barcode result screen.
CookbookRecipe _draftFromBarcode(Map<String, dynamic> m) {
  final now = DateTime.now();
  return CookbookRecipe(
    name: '',
    createdAt: now,
    updatedAt: now,
    ingredients: [
      CookbookIngredient(
        name: m['prefillName'] as String? ?? '',
        grams: (m['prefillAmount'] as double?) ?? 100,
        kcalPer100g: (m['prefillKcal'] as double?) ?? 0,
        proteinPer100g: m['prefillProtein'] as double?,
        carbsPer100g: m['prefillCarbs'] as double?,
        fatPer100g: m['prefillFat'] as double?,
        source: 'off',
        barcode: m['prefillBarcode'] as String?,
      ),
    ],
  );
}
