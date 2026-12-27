# Platewise — developer guide

The Flutter app. For what it does and the privacy model, see the
[repository README](../README.md); for user help, the pages in `help/`
(published at [iwozere.github.io/e-food](https://iwozere.github.io/e-food/)).

## Commands

Run from this folder:

```bash
flutter pub get
flutter analyze            # must stay at "No issues found"
flutter test               # unit and widget tests (sqflite via ffi)
flutter run                # Android or iOS device / emulator
flutter build apk --release
```

CI (`.github/workflows/flutter-ci.yml`) runs analyze and test on every push to
`main` and on pull requests.

## Stack

| Area | Choice |
|---|---|
| UI | Flutter (Material 3, `material_ui`), go_router with a 5-tab `StatefulShellRoute` |
| State | flutter_riverpod 3 |
| Storage | sqflite, `platewise.db`, schema v13 (FTS4 for history search) |
| Nutrition data | Bundled SQLite: USDA SR Legacy (`assets/db/usda_nutrition.db`), Swiss Food Composition Database (`assets/db/sfcd.db`), German BLS 4.0 (`assets/db/bls.db`) |
| AI | Gemini REST API with JSON response schemas (meal photos, recipe import, fridge scan, recipe ideas) |
| Barcodes | mobile_scanner + Open Food Facts (cached 30 days) |
| Secrets | flutter_secure_storage for the Gemini key |
| Strings | gen-l10n, `lib/l10n/app_en.arb` (template) and `app_de.arb` |
| Help | `help/` HTML, shown offline with webview_flutter |

## Layout

```
lib/
  core/
    database/   app_database.dart (schema + migrations), one repository per area
    services/   Gemini, recipe import, fridge AI, USDA/SFCD/BLS lookups, images, backup
    units/      unit preferences, formatting and parsing (display only)
    router/     routes and the tab shell
  features/     one folder per area: capture, results, barcode, cookbook, cookmode,
                dishes, fridge, kitchen, history, insights, settings, help, shared
  models/
  l10n/         ARB files and generated localizations
help/           help pages (en, de), CSS/JS and media
test/           unit and widget tests
integration_test/  help recordings (run on an emulator, see tool/help_capture)
tool/, scripts/    asset builders, evaluation harness, help media tools
```

### Routes

Tabs: `/` (Log, camera), `/kitchen?tab=recipes|dishes|fridge`, `/history`,
`/insights`, `/settings`.

Full screen: `/results`, `/scan`, `/barcode-result`, `/barcode-meal-builder`,
`/history/:id`, `/history/:id/edit`, `/dishes/new`, `/dishes/:id`,
`/dishes/:id/edit`, `/cookbook/new`, `/cookbook/import`, `/cookbook/:id`,
`/cookbook/:id/edit`, `/cookbook/:id/cook`, `/fridge/add`, `/fridge/scan`,
`/fridge/scan-photo`, `/fridge/cook`, `/help?section=<topic>`.

### Database (v13)

| Table | Holds |
|---|---|
| `meals`, `meal_items`, `meals_fts` | Logged meals and their items; full-text search |
| `cached_products` | Open Food Facts lookups and manually entered products |
| `recipes`, `recipe_items` | **Cooked dishes** (a weighed batch). The table names predate the UI name. |
| `cookbook_recipes`, `cookbook_ingredients`, `cookbook_steps` | **Recipes** (templates per serving) |
| `pantry_items` | The fridge |

Migrations live in `AppDatabase._upgradeMealsSchema`; each schema bump is noted
in the change request that introduced it.

## Rules worth knowing

- **Grams and kcal in storage.** The database, models and Gemini prompts use g,
  kcal and cm. Units and kitchen measures are display/input only (`core/units`).
- **Calories from databases first.** AI values are used only when no plausible
  database match exists, and are marked as estimates in the UI.
- **Strings go through ARB files** in both languages; `flutter gen-l10n` runs on
  build.
- **Help stays in sync.** A help topic per `HelpSection`; `test/help_pages_test.dart`
  fails if a page, link or image is missing.

## Assets and tools

| Task | Command |
|---|---|
| Rebuild the USDA database | `python scripts/build_usda_db.py` |
| Rebuild the SFCD database | `python tool/build_sfcd.py` (needs `openpyxl`) |
| Rebuild the BLS database | `python tool/build_bls.py` (needs `openpyxl`; see `docs/release-and-assets.md`) |
| Check for a newer BLS | `python tool/check_bls_update.py` (also runs monthly in GitHub Actions) |
| Regenerate the app icon | `python scripts/build_app_icon.py`, then `dart run flutter_launcher_icons` |
| Accuracy evaluation | see `tool/eval/README.md` |
| Help screenshots and clips | see `tool/help_capture/README.md` |

Both databases are committed, so a fresh clone runs without rebuilding them.
