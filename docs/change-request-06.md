# Change Request 06 — Recipes (Cookbook) · "Cooked dishes" rename · Recipe import

## Context

Platewise (formerly ForkScale, renamed in CR-09) v9 schema. CR-03-B introduced a "Recipe" entity (`recipes` +
`recipe_items`, `lib/models/recipe.dart`, `lib/features/recipes/`). Functionally it
is a **cooked batch**: the user enters the ingredient weights actually used plus the
weighed final pot (`yield_g`); the app derives `kcal_per_100g` and logs portions via
`LogPortionSheet`.

What is missing is a **recipe in the cooking sense**: a reusable template that says
what to buy and how to cook it for N servings, without a measured yield. This CR adds
that template ("Recipe") and renames the existing entity to **"Cooked dish"**.

```
Recipe (template)  ──"Cook this"──▶  Cooked dish (existing entity)  ──"Log portion"──▶  Meal
 servings, steps,                     actual grams + weighed pot          (unchanged)
 ingredients in g, source             yield → kcal/100g
```

Decisions taken (2026-12-27):

- Existing entity is renamed to **"Cooked dishes"** in the UI.
- **Grams only.** All recipe ingredient amounts are stored and shown in grams.
  Kitchen units (pcs, tbsp, cups) and imperial units are a separate CR (CR-08).
- **Import from URL / photo comes early** (right after the core model), and manual
  text entry + barcode entry must be available as ingredient input from the start.

Sub-requests:

- **CR-06-A** — Rename "Recipes" → "Cooked dishes"; new **Kitchen** tab · raised 2026-12-27
- **CR-06-B** — Recipe (template) model, editor (manual text search + barcode), detail
  with servings scaler, "Cook this" → Cooked dish · raised 2026-12-27
- **CR-06-C** — Recipe import: from URL, from photo, from pasted text · raised 2026-12-27
- **CR-06-D** — "Log a serving" without cooking, "Save dish as recipe", history links ·
  raised 2026-12-27
- **CR-06-E** — Cook mode: step-by-step, timers, screen kept awake · raised 2026-12-27

Out of scope: kitchen/imperial units (CR-08), fridge-based recipe search (CR-07),
shopping list, meal planning.

---

### CR-06-A — Rename to "Cooked dishes" + Kitchen tab

**Problem:** The word "Recipe" is about to mean the template. Keeping it for the
cooked batch would make the UI ambiguous.

#### A.1 — Navigation

- Bottom-nav tab **"Recipes" → "Kitchen"** (de: "Küche"), same position.
- The Kitchen tab hosts a segmented control at the top:
  **Recipes | Cooked dishes** (CR-07 adds a third segment, **Fridge**).
- Last selected segment is remembered for the session.
- While here, localise the bottom-nav labels: they are currently hard-coded English
  strings in `app_router.dart` (`'Log'`, `'Recipes'`, `'History'`, …).

#### A.2 — Routes

| Old | New |
|---|---|
| `/recipes` | `/kitchen` (segment via `?tab=recipes\|dishes\|fridge`) |
| `/recipes/new` | `/dishes/new` |
| `/recipes/:id` | `/dishes/:id` |
| `/recipes/:id/edit` | `/dishes/:id/edit` |
| — | `/cookbook/new`, `/cookbook/:id`, `/cookbook/:id/edit`, `/cookbook/import` |

Keep `/dishes/new` before `/dishes/:id` (same ordering caveat as today).
The Barcode Result "Add to recipe" button becomes **"Add to…"** with a choice:
*New cooked dish* / *New recipe* / *Existing recipe* (see B.4).

#### A.3 — Code rename (no DB table rename)

| Old | New |
|---|---|
| `Recipe` (`models/recipe.dart`) | `CookedDish` (`models/cooked_dish.dart`) |
| `RecipeItem` | `DishItem` |
| `RecipesRepository` | `CookedDishesRepository` |
| `features/recipes/*` | `features/dishes/*` |
| `recipesRepositoryProvider`, `recipesChangesProvider` | `dishes…` equivalents |
| `MealSource.recipePortion` | unchanged value `'recipe_portion'` in DB; Dart name may become `dishPortion` |

**SQLite table names stay `recipes` / `recipe_items` and column `meals.recipe_id`
stays.** Renaming tables is possible but risks FK breakage on older Android SQLite
builds and buys nothing. The mapping is documented in a comment on
`CookedDishesRepository` and in `docs/architecture-decisions.md`.

#### A.4 — Strings (en / de)

All `recipes*` / `recipe*` / `editor*` ARB keys that refer to the batch are renamed to
`dishes*` / `dish*` and reworded ("No cooked dishes yet", "New cooked dish",
"Go to dish", "Edit dish", source badge "🍳 Cooked dish"). New `recipe*` keys are
introduced for the template in CR-06-B.

**Effort:** small–medium (mechanical, wide).

---

### CR-06-B — Recipe (template) model, editor, detail, "Cook this"

#### B.1 — Schema (migration v9 → v10)

```sql
CREATE TABLE cookbook_recipes (
  id              INTEGER PRIMARY KEY AUTOINCREMENT,
  name            TEXT NOT NULL,
  description     TEXT,
  servings        INTEGER NOT NULL DEFAULT 2,   -- servings the amounts below produce
  prep_min        INTEGER,
  cook_min        INTEGER,
  tags            TEXT,                         -- comma-separated, lowercase
  photo_path      TEXT,
  source_url      TEXT,                         -- set by URL import
  source_kind     TEXT NOT NULL DEFAULT 'manual', -- manual|url|photo|text|ai|dish
  notes           TEXT,
  favorite        INTEGER NOT NULL DEFAULT 0,
  learned_yield_ratio REAL,                     -- avg(cooked yield / raw weight), CR-06-D
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);

CREATE TABLE cookbook_ingredients (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  recipe_id        INTEGER NOT NULL REFERENCES cookbook_recipes(id) ON DELETE CASCADE,
  name             TEXT NOT NULL,
  grams            REAL NOT NULL,               -- for `servings` servings
  kcal_per_100g    REAL NOT NULL,
  protein_per_100g REAL,
  carbs_per_100g   REAL,
  fat_per_100g     REAL,
  source           TEXT NOT NULL DEFAULT 'manual', -- manual|off|swiss_fcd|usda|ai_estimate
  barcode          TEXT,
  original_text    TEXT,                        -- e.g. "2 large eggs" from an import
  optional         INTEGER NOT NULL DEFAULT 0,
  group_name       TEXT,                        -- e.g. "Sauce"
  sort_order       INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE cookbook_steps (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  recipe_id     INTEGER NOT NULL REFERENCES cookbook_recipes(id) ON DELETE CASCADE,
  sort_order    INTEGER NOT NULL,
  text          TEXT NOT NULL,
  timer_seconds INTEGER
);

ALTER TABLE recipes ADD COLUMN template_id INTEGER
  REFERENCES cookbook_recipes(id) ON DELETE SET NULL;   -- cooked dish → recipe
ALTER TABLE recipes ADD COLUMN cooked_at INTEGER;

CREATE INDEX idx_cookbook_ingredients_recipe ON cookbook_ingredients(recipe_id);
CREATE INDEX idx_cookbook_steps_recipe       ON cookbook_steps(recipe_id);
CREATE INDEX idx_dishes_template             ON recipes(template_id);
```

The same DDL goes into `onCreate` for fresh installs. Backup needs no change:
`BackupService` zips the whole `fork_scale.db`.

#### B.2 — Models

- `CookbookRecipe` (with `List<CookbookIngredient> ingredients`, `List<CookbookStep> steps`).
- Derived getters: `totalGrams`, `totalKcal`, `kcalPerServing = totalKcal / servings`,
  macro totals (null-skipping sum, same rule as today's `Recipe._sumMacro`).
- `scaledTo(int servings)` returns a copy with every `grams` multiplied by
  `servings / this.servings`. Pure function, unit tested.
- **Kcal per serving needs no yield.** Yield only matters for logging by weight,
  which happens on the Cooked dish.

#### B.3 — `CookbookRepository`

Same shape as today's `RecipesRepository`: transactional insert/update (delete +
reinsert children), `changes` stream, `getAll()` with one batched child query,
`search(query, tags)`, `toggleFavorite(id)`.

#### B.4 — Recipe Editor (`features/cookbook/cookbook_editor_screen.dart`)

Fields: photo, name *, servings * (stepper, 1–20), prep/cook minutes, tags (chips),
description, notes, ingredient list, step list (reorderable, optional timer per step).

**Ingredient input. All four paths are available from the first release:**

1. **Text search.** Reuse the existing add-ingredient sheet (SFCD search + USDA
   lookup). Extract it from `recipe_editor_screen.dart` into a shared widget
   `features/shared/ingredient_picker_sheet.dart` so dish and recipe editors share it.
2. **Barcode.** A "Scan" button in the picker opens `BarcodeScannerScreen` in **pick
   mode**: it pops with the `CachedProduct` instead of navigating to the result screen.
   The product becomes an ingredient with OFF kcal and macros and `source: 'off'`.
3. **Manual.** Name + kcal/100 g (+ optional macros), as today.
4. **From the Barcode Result screen.** "Add to… → Existing recipe" shows a recipe
   picker and appends the product.

Amounts are always grams (CR-08 adds units). Save validates name, servings ≥ 1 and at
least one ingredient.

#### B.5 — Kitchen › Recipes list

- Card grid like today's list: photo or placeholder, name, **kcal per serving**,
  servings, total time, favourite star.
- Search field, tag filter chips, sort (recently used · name · kcal/serving).
- FAB **"+"** opens a menu: *New recipe* · *Import from link* · *Import from photo* ·
  *Paste recipe text*.

#### B.6 — Recipe Detail (`/cookbook/:id`)

- Header: photo, name, time, tags, source link (opens in browser) when `source_url`.
- **Servings scaler** (– N +): ingredient grams and totals update live (display only,
  the stored recipe is not changed).
- Summary: kcal per serving, macro chips per serving, total kcal.
- Ingredient list, grouped by `group_name`. Rows with `source = 'ai_estimate'` carry
  a small "estimated" marker.
- Steps (numbered).
- Primary action **"Cook this"**. Secondary: *Log a serving* (CR-06-D), *Edit*,
  *Duplicate*, *Delete*.

#### B.7 — "Cook this" → Cooked dish

1. Opens the **Dish editor** prefilled from the recipe, scaled to the servings shown
   in the scaler:
   - name `"{recipe name}"`, ingredients copied with scaled grams, kcal and macros,
     `template_id`, `cooked_at = now`;
   - `yield_g` is empty, with hint *"Weigh the finished dish"*. If
     `learned_yield_ratio` exists, show an expected value as placeholder text but do
     not prefill it, so the user still weighs.
2. The user adjusts the grams they really used and enters the weighed yield.
3. Save creates a new `recipes` row and opens `LogPortionSheet` for it immediately
   (skippable).

Every cook creates a new Cooked dish. This also fixes a CR-03 weakness: Meal Detail
reads ingredient cards live from `recipe_items`, so editing a dish rewrote past meals.
With one dish per cooking session that no longer happens in normal use.

**Effort:** large (core of the CR).

---

### CR-06-C — Recipe import (URL · photo · pasted text)

All three paths produce the same intermediate **`ImportedRecipe`** and end in one
**Import Review screen**, where the user corrects things before saving.

#### C.1 — Shared pipeline

```
source ──▶ extract (JSON-LD / Gemini) ──▶ ImportedRecipe (raw lines)
       ──▶ normalise (Gemini: line → name + grams [+ kcal estimate])
       ──▶ enrich (SFCD / USDA / OFF lookup, prefer DB values over AI)
       ──▶ Import Review screen ──▶ CookbookRecipe (saved)
```

- **Normalise.** One Gemini text call per recipe converts ingredient lines
  (`"2 large eggs"`, `"1 EL Olivenöl"`, `"a pinch of salt"`) into
  `{name, grams, kcal_per_100g_estimate, protein/carbs/fat estimates, optional}`.
  It uses `responseSchema` like the analysis prompt. `original_text` keeps the
  source line.
- **Enrich.** Reuse the matching logic from `GeminiService._parseAndEnrich`. A
  confident USDA/SFCD match replaces the AI estimate (`source = 'usda' | 'swiss_fcd'`).
  Otherwise the row keeps `source = 'ai_estimate'`.
- New service **`RecipeImportService`** (`core/services/recipe_import_service.dart`).
  Prompt and schema go in a Flutter-free `recipe_import_prompt.dart`, same pattern as
  `gemini_prompt.dart`, so `tool/eval` can test it. Uses `geminiModel`.
- Gemini key missing → URL import still works when JSON-LD is present, but ingredient
  lines stay unparsed (grams = 0, flagged) for manual completion; photo/text import
  shows the existing "Gemini key required" message.

#### C.2 — From URL

- Entry points: Kitchen FAB → *Import from link* (text field, prefilled from clipboard
  when it holds a URL). Optionally later: Android share-intent / iOS share extension
  (separate CR; platform plumbing).
- Fetch the page on-device with `http` (timeout 15 s, max 2 MB).
- **Primary extraction:** parse `<script type="application/ld+json">` blocks and find
  `@type: Recipe` (also inside `@graph` arrays). Map `name`, `recipeYield` → servings,
  `prepTime`/`cookTime` (ISO 8601 durations), `recipeIngredient[]`,
  `recipeInstructions` (string, `HowToStep[]`, or `HowToSection[]` → `group`),
  `image` (download and store locally like other photos), `keywords` → tags.
- **Fallback** (no JSON-LD): strip the HTML to visible text, cap it at ~30 k chars,
  and send it to Gemini with the recipe-extraction schema.
- `source_url` and `source_kind = 'url'` are stored. Duplicate check: if a recipe
  with the same `source_url` exists, offer *Open existing* / *Import again*.

#### C.3 — From photo

- Kitchen FAB → *Import from photo*: camera or gallery, up to 4 images (a recipe often
  spans two cookbook pages, or the user has screenshots).
- Images go through `ImageService` resizing, then one Gemini vision call with the
  recipe-extraction schema (title, servings, times, ingredient lines, steps). Then the
  shared normalise + enrich steps.
- If the photo shows a finished dish rather than recipe text, return a clear error
  (*"No recipe text found. To log a meal, use the camera on the Log tab."*). The
  schema includes a `contains_recipe: bool`.
- The first image can optionally become the recipe photo (toggle on the review screen).

#### C.4 — From pasted text

- Multiline field. Text goes to the same Gemini extraction call (text-only), then
  normalise + enrich. Covers messages, notes apps, and sites that block fetching.

#### C.5 — Import Review screen

- Editable name, servings, times, tags.
- Ingredient rows: name · grams · kcal/100 g, with the `original_text` shown small
  underneath. Rows needing attention are highlighted: grams = 0, `ai_estimate`
  source, or "to taste" items. Each row has a *Search instead* action that opens the
  ingredient picker (text search or barcode) to replace the match.
- Steps editable and reorderable.
- Live summary: kcal per serving, plus the count of unverified ingredients.
- *Save recipe* → Recipe Detail.

#### C.6 — Privacy / cost notes

- The URL is fetched by the device. Page content goes to Gemini only in the no-JSON-LD
  fallback, and only the stripped text.
- One import is at most 2 Gemini calls (extract + normalise). The JSON-LD path needs
  only the normalise call.

**Effort:** medium–large.

---

### CR-06-D — Log a serving · Save dish as recipe · history links

- **Log a serving (no cooking).** From Recipe Detail: choose servings (0.5 steps),
  then save a meal with `total_kcal = kcalPerServing × n` and macros scaled the same
  way. New `MealSource.recipeServing` (`'recipe_serving'`) and new column
  `meals.cookbook_recipe_id` (FK `ON DELETE SET NULL`, migration v10 if shipped
  together with B, otherwise v11). Meal Detail shows the recipe's ingredients scaled
  to the logged servings, read-only, with "Go to recipe".
- **Learned yield.** When a dish created by "Cook this" is saved, update the recipe's
  `learned_yield_ratio` as a running average (last 5 cooks) of
  `yield_g / sum(ingredient grams)`. It is used for the placeholder in B.7 and
  displayed as "≈ {g} g per serving when cooked".
- **Save dish as recipe.** Cooked Dish Detail → overflow → *Save as recipe*. Asks how
  many servings the batch was, then creates a `cookbook_recipes` row with the dish's
  ingredients (`source_kind = 'dish'`) and links the dish via `template_id`.
- **History / Meal Detail.** For dish portions with a `template_id`, show
  "Cooked {date} from *{recipe}*" with links to both.

**Effort:** medium.

---

### CR-06-E — Cook mode

- Full-screen page from Recipe Detail ("Start cooking") or from the Dish editor
  opened by "Cook this".
- Swipeable steps with large text. The ingredient checklist sits on a pull-up sheet,
  with grams scaled to the chosen servings.
- A step with `timer_seconds` shows a start button. Running timers stay visible as a
  chip row, and a local notification fires when one ends. This needs
  `flutter_local_notifications` (also wanted for meal reminders on the roadmap).
- Screen kept awake while cook mode is open (`wakelock_plus`).
- Last step → *"Done — weigh the dish"* → Dish editor (B.7).

**Effort:** medium.

---

## DB migration summary

| Version | Change |
|---|---|
| v10 | `cookbook_recipes`, `cookbook_ingredients`, `cookbook_steps`; `recipes.template_id`, `recipes.cooked_at`; `meals.cookbook_recipe_id`; indexes. |
| v11 | `meals.servings` (CR-06-D Log a serving). |

## Files touched

| Area | Files |
|---|---|
| Rename | `models/recipe*.dart` → `cooked_dish*.dart`, `features/recipes/` → `features/dishes/`, `core/database/recipes_repository.dart`, `core/services/providers.dart`, `core/router/app_router.dart`, `features/history/meal_detail_screen.dart`, `features/barcode/barcode_result_screen.dart`, tests referencing `Recipe` |
| New | `models/cookbook_recipe.dart`, `models/cookbook_ingredient.dart`, `models/cookbook_step.dart`, `core/database/cookbook_repository.dart`, `features/kitchen/kitchen_screen.dart`, `features/cookbook/*` (list, detail, editor, import, review, cook mode), `features/shared/ingredient_picker_sheet.dart`, `core/services/recipe_import_service.dart`, `core/services/recipe_import_prompt.dart` |
| DB | `core/database/app_database.dart` (v10) |
| l10n | `l10n/app_en.arb`, `l10n/app_de.arb` |

## Dependencies

| Package | Why | Phase |
|---|---|---|
| ~~`html` (Dart team)~~ | Not needed: regex extraction (see Implementation status) | C |
| `wakelock_plus` | Keep the screen on in cook mode | E |
| `flutter_local_notifications` | Timer alarms | E |

## Error handling / edge cases

- URL returns non-HTML, 4xx/5xx, timeout, or a paywall/login page → *"Couldn't read
  a recipe from this page"* with *Paste text instead*.
- JSON-LD with several `Recipe` objects → take the first with `recipeIngredient`.
- `recipeYield` like `"4 servings"`, `["4", "4 portions"]`, `"Makes 12 cookies"` →
  parse the first integer, default 2, editable on review.
- Ingredient with no sensible weight ("salt to taste") → grams 0, kcal 0, not counted,
  marked optional.
- Recipe deleted → linked cooked dishes and meals keep working (`ON DELETE SET NULL`).
- Servings scaler with a fractional result → grams rounded to 1 g for display, stored
  unrounded.

## Implementation order (suggested)

1. CR-06-A rename + Kitchen tab (keep it as its own commit/PR to keep diffs readable).
2. CR-06-B model, repository, migration, shared ingredient picker (text + barcode pick
   mode), editor, list, detail with scaler, "Cook this".
3. CR-06-C import: JSON-LD URL → review screen first, then Gemini normalise/enrich,
   then photo and pasted text.
4. CR-06-D log a serving, learned yield, save dish as recipe, history links.
5. CR-06-E cook mode.

Tests per phase: `scaledTo`, `kcalPerServing`, migration v9→v10 on a populated DB,
JSON-LD parser fixtures (plain, `@graph`, `HowToSection`, missing fields), Gemini
normalise parsing (reuse the repair approach of `gemini_parse_test.dart`),
"Cook this" prefill.

## Open questions

- Should recipes imported from the web store the full step text, or only a link plus
  ingredients (copyright-cautious)? Proposal: store it. The app is personal and
  local-only, with no sharing.
- Tags: free text, or a fixed starter set (breakfast, lunch, dinner, snack, vegetarian,
  quick) plus free text? Proposal: starter set plus free text.

## Implementation status

2026-12-27, branch `feature/platewise-recipes` (after CR-09 rename):

| Part | Status |
|---|---|
| CR-06-A rename + Kitchen tab | **Done.** Models/repository/screens renamed (`CookedDish`, `DishItem`, `CookedDishesRepository`, `features/dishes/`), routes `/dishes/*` and `/kitchen?tab=recipes\|dishes`. Bottom-nav labels are now localised. |
| CR-06-B recipe model, editor, detail, Cook this | **Done.** Schema v10, `CookbookRecipe` / `CookbookIngredient` / `CookbookStep`, `CookbookRepository`. Shared `features/shared/` widgets (ingredient picker with text search, barcode and manual entry; ingredient row; photo picker) are used by both editors. Barcode result offers "Add to…" (new cooked dish, new recipe, existing recipe). |
| CR-06-C import | **Done** for URL (JSON-LD, Gemini fallback), photos (up to 4) and pasted text, with USDA enrichment. The review screen is the recipe editor opened on an unsaved draft: estimated rows are highlighted and each row has "search the database instead". |
| CR-06-D | **Done.** "Log a serving" on Recipe Detail (0.5-serving steps) saves a `recipe_serving` meal that keeps the scaled ingredients as meal items, so it stays correct when the recipe is edited or deleted; `meals.servings` added in schema **v11**. Meal Detail shows the logged ingredients, the servings and "Go to recipe"; dish portions show "Cooked {date} from {recipe}". Cooked Dish Detail → ⋮ → "Save as recipe" asks for the batch's servings, creates the recipe (`source_kind = 'dish'`, learned yield from the dish) and links the dish. |
| CR-06-E cook mode | **Done.** `/cookbook/:id/cook` from "Start cooking" (Recipe Detail) or the play button in the dish editor opened by "Cook this". Swipeable steps, ingredient checklist with scaled grams, screen kept on (`wakelock_plus`), timers with a chip row and a local notification (`flutter_local_notifications`). Steps have no timer field in the editor yet, so the duration is also read from the step text ("20 minutes", "25–30 Min.", "1 Std. 10 Min."). Last step → "Done — weigh the dish" → dish editor. |

Deviations from the spec above:

- No `html` package. JSON-LD blocks and visible text are extracted with regular expressions in `recipe_import_prompt.dart`, which is enough for `<script type="application/ld+json">` and avoids a dependency.
- The learned yield ratio is an exponential moving average (weight 1/3), not a strict average of the last 5 cooks: same effect, no history table.
- The barcode scanner's former `forRecipe` flag is now `pickMode`, because it means "return the product to the caller" (the meal builder uses it too).
- `meals.cookbook_recipe_id` was added in v10 already (CR-06-D), so that phase needs no new migration.
- Log a serving stores the scaled ingredients on the meal (as meal items) instead of reading the recipe at display time, and needs `meals.servings`, hence v11 (CR-07's fridge moves to v12, CR-08 to v13).
- Timer alerts use inexact scheduling on Android: exact alarms need a permission the user must grant (or Play review for `USE_EXACT_ALARM`). While cook mode is open the in-app timer alerts on time and replaces the scheduled notification; in the background Android may deliver it a little late.
- Android build: core library desugaring on and `compileSdk` at least 37, both required by `flutter_local_notifications`.
- Cook this copies the recipe's photo to the dish, so photo reference counting on meal delete now also checks `cookbook_recipes`.

Fixed along the way (existing bugs in the cooked-dish code): "Duplicate" failed because `CookedDish.copyWith(id: null)` kept the id; deleting a dish left its photo file behind (it is now removed when no meal, dish or recipe uses it); deleting an ingredient row in the editor showed stale values in the rows below; the editor's scale-chip row and summary bar could overflow on narrow screens.

Tests: `cookbook_model_test.dart`, `cookbook_repository_test.dart` (including the v9→v10 upgrade), `recipe_import_test.dart` (JSON-LD fixtures, response parsing, import pipeline with a mock HTTP client), `recipe_serving_test.dart` (logged servings, dish → recipe link, v10→v11 upgrade), `step_timer_test.dart`, `kitchen_screens_test.dart` (screens rendered through the real router at phone width, including Log a serving, Save as recipe and cook mode with a fake clock and fake notifications).

Still to verify by hand on a device: timer notifications with the app in the background (Android and iOS), the screen staying on in cook mode, import from a few real recipe sites, photo import with a real cookbook page, and the Cook this → weigh → log portion flow.
