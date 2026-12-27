# Change Request 11 — German nutrient database (BLS 4.0) as a second reference

## Context

Calories come from the AI estimate, corrected by the bundled **USDA SR Legacy** table
when a name match agrees with the model (`UsdaService.lookup` + `isPlausible`). USDA
is weak in two places:

- **Prepared dishes.** SR Legacy is mostly single ingredients. "Potato salad with
  mayonnaise", "Lasagne al forno" or "Rührei in Butter" fall back to the AI guess.
- **German foods and names.** Half the app's users see German. The ingredient picker
  only searches the small Swiss table (SFCD, ~1,190 items).

The **Bundeslebensmittelschlüssel (BLS) 4.0** from the Max Rubner-Institut (MRI)
covers both, and since 16 Dec 2025 it is free open data.

Decisions (2026-12-27): use BLS 4.0 as a bundled, offline reference next to USDA;
refresh it from a script when the MRI publishes a new version; show attribution;
keep SFCD next to BLS in the picker; show the app version so a screenshot tells
which build the user runs.

Implementation status: all parts (A–F) done 2026-12-27.
CR-11-B measured offline (`test/nutrition_reference_test.dart`, 40 typical names
with typical AI guesses): USDA alone matched 26, USDA + BLS 35, none lost. The
photo eval in `tool/eval/` has no dataset in the repo, so it was not run.

Sub-requests:

- **CR-11-A** — Build script and bundled `bls.db` · raised 2026-12-27
- **CR-11-B** — BLS in the photo and import calorie lookup · raised 2026-12-27
- **CR-11-C** — BLS in the ingredient picker · raised 2026-12-27
- **CR-11-D** — Data sources and attribution screen · raised 2026-12-27
- **CR-11-E** — Update check · raised 2026-12-27
- **CR-11-F** — App version visible in the app · raised 2026-12-27

---

## Findings (checked 2026-12-27)

### Licence

- https://www.blsdb.de/download: the data are open data under **CC BY 4.0**; the MRI
  must be named as publisher. Required citation:
  > Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS), Version 4.0 —
  > Deutsche Nährstoffdatenbank. Karlsruhe. DOI: 10.25826/Data20251217-134202-0
- Documentation §9.3 (in the zip): free and without licence barriers, explicitly for
  "App- und Softwareentwicklung" and food industry use. No registration, no fees.
- CC BY 4.0 allows commercial use and redistribution of an adapted database
  (our trimmed SQLite) **with attribution and a note that it was changed**. Same
  terms as the SFCD we already ship. → **Usable.**

### File

| | |
|---|---|
| Download | `https://www.blsdb.de/assets/uploads/BLS_4_0_2025_DE.zip`, 14.3 MB, no login |
| Contents | `BLS_4_0_Daten_2025_DE.xlsx` (data), `BLS_4_0_Components_DE_EN.xlsx` (nutrient list), `BLS_4_0_Dokumentation_DE.pdf` |
| Errata | separate PDF on https://www.blsdb.de/bls (manual check, see E) |
| Rows | 7,140 foods, one sheet, 418 columns |
| Columns | `BLS Code`, `Lebensmittelbezeichnung` (de), `Food name` (en), then per nutrient: value, `Datenherkunft`, `Referenz` |
| Units | per 100 g edible portion |
| Needed codes | `ENERCC` kcal, `PROT625` protein, `CHO` available carbs, `FAT` fat, `FIBT` fibre |
| Completeness | all 7,140 rows have an English name, kcal, protein, carbs and fat (verified) |
| Dishes | groups `X` (1,165, mostly plant-based) and `Y` (885, mostly animal-based) are recipe-calculated dishes |
| Code | `[letter][6 chars]`; letter = main food group (B–Y) |
| API | none; download only |
| Cadence | "regularly updated", no fixed schedule |

Trimmed to the five values above, the SQLite file is **~1.6 MB** with both name indexes (USDA is 1.3 MB).

**No recipes.** Dish values are computed from MRI's internal recipes, but ingredient
lists and steps are not published. BLS improves calorie numbers; it is not a
recipe catalogue (that question stays open, see Out of scope).

### Pre-existing gap found while checking

The app ships **SFCD** (opendata.swiss terms "BY": open use, source must be named;
`build_sfcd.py` wrongly said CC BY 4.0, corrected in D) and uses **Open Food Facts (ODbL)** but shows no
attribution for either. ADR-007 also says `sfcd.db` is not committed, but it is.
CR-11-D fixes both.

---

### CR-11-A — Build script and bundled database

`platewise/tool/build_bls.py`, same style as `build_sfcd.py`:

1. Downloads the zip (or takes `--zip PATH`), prints its SHA-256.
2. Reads the data sheet with openpyxl. Finds columns by **code prefix of the header,
   first occurrence** (`ENERCC …` value column, not its `Datenherkunft`/`Referenz`),
   so a column reorder in a later version doesn't break it. Fails loudly if a code or
   the three name columns are missing.
3. Writes `assets/db/bls.db`:

   ```sql
   CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
   -- source_version '4.0', source_date, source_sha256, built_at, licence, citation
   CREATE TABLE foods (
     code TEXT PRIMARY KEY,      -- 'X1A2040'
     name_de TEXT NOT NULL,
     name_en TEXT NOT NULL,
     food_group TEXT NOT NULL,   -- first letter of code
     is_dish INTEGER NOT NULL,   -- 1 for groups X and Y
     kcal_per_100g REAL NOT NULL,
     protein_per_100g REAL, carbs_per_100g REAL, fat_per_100g REAL, fiber_per_100g REAL
   );
   CREATE INDEX foods_name_en ON foods(name_en COLLATE NOCASE);
   CREATE INDEX foods_name_de ON foods(name_de COLLATE NOCASE);
   ```
   Then `VACUUM`.
4. Prints a **change report** against the previous `bls.db` if one exists: rows
   added/removed, and kcal changes over 10 %. Used when refreshing (E).

App side:

- `pubspec.yaml`: add `assets/db/bls.db`. The file is committed (like the others).
- `AppDatabase`: `blsDb` getter, `_blsAssetVersion = 1`, `_copyAssetIfStale`, read-only,
  closed in `closeAll()`. Missing asset → `null`, callers degrade like SFCD.
- `docs/release-and-assets.md`: "Regenerate BLS" section.
- `docs/architecture-decisions.md`: ADR-0xx for BLS; correct ADR-007 ("committed").

### CR-11-B — Calorie lookup uses USDA and BLS

New `NutritionReferenceService` (`lib/core/services/nutrition_reference_service.dart`)
wraps `UsdaService` and a new `BlsService`; `GeminiService` and
`RecipeImportService` call it instead of `UsdaService` directly.

Order for a name (the model's English `item.name` / `nameEn`):

1. USDA alias (`usdaAliases`) — curated, wins outright (unchanged).
2. Exact name in USDA, then in BLS `name_en`.
3. Best scored candidate from **both** tables; ties → USDA for single ingredients,
   BLS when the BLS row `is_dish`.
4. `isPlausible` against the AI estimate (unchanged rule) before anything overrides.

`BlsService` matching needs its own `isSameFood`: BLS English names are not
"Head, qualifier" like USDA but "Pork schnitzel (thick flank) raw" and
"Potato salad with bacon and marinade (vegetable stock)". Rules:

- Head = text before the first `(` or `,`; drop trailing state words
  (`raw`, `fried`, `boiled`, …) from the head but use them in scoring, so "fried"
  queries prefer fried rows and plain queries prefer raw/neutral ones.
- Text in parentheses counts for coverage but not against specificity.
- Same "other form" guard as USDA (`dried`, `powder`, …).
- Optional `blsAliases` map (code → names), only if the eval shows a need.

Storage: `meal_items.usda_matched` stays (old rows). Add
`meal_items.nutrition_source TEXT` (`'usda' | 'bls' | NULL`), schema **v14**,
backfill `'usda'` where `usda_matched = 1`. Cookbook ingredients already have a
`source` string → add `'bls'`; editor badge `BLS`. (The `FoodSource` enum named here first was unused and was removed instead.)

The results screen hint "not matched in database" becomes true for either source.

**Acceptance:** run `tool/eval/run_eval.dart` before and after. Match rate on the
eval set must not drop; dish photos should gain matches. Add unit tests for
`BlsService.scoreMatch/isSameFood` with real BLS names (≥ 20 cases, incl. the
"schnitzel raw vs fried" and "potato salad variants" traps), and a test that every
`blsAliases` code exists.

### CR-11-C — Ingredient picker

`ingredient_picker_sheet.dart` searches BLS (`name_de` and `name_en`, `LIKE`, 20 rows,
shorter names first) and SFCD, merged, BLS first. Name shown in the app language
(`name_de` in German, `name_en` otherwise). Source `'bls'`.

SFCD stays (decided 2026-12-27): both tables are searched, results merged, BLS
first; exact duplicates by shown name are collapsed to the BLS row.

### CR-11-D — Data sources and attribution

- **Settings → Data sources** (last entry, above the version line), en/de, one card per source:

  | Source | Licence | Shown text |
  |---|---|---|
  | USDA FoodData Central, SR Legacy | public domain | credit (courtesy) |
  | BLS 4.0, Max Rubner-Institut | CC BY 4.0 | citation above, DOI link, "adapted: subset of nutrients" |
  | Swiss Food Composition Database, FSVO | opendata.swiss "BY" (open use, name the source) | name, link, "adapted" |
  | Open Food Facts | ODbL / DbCL | "Product data from Open Food Facts, openfoodfacts.org" |

  Links open in the browser; licence names link to the licence text.
- Help pages en/de: short "Data sources" part in the `privacy` section (or a new
  `sources` section if it reads better), same list.
- `README.md` (root): "Data sources" line with licences.

### CR-11-E — Keeping it current

- `.github/workflows/bls-check.yml`, monthly + manual, runs
  `platewise/tool/check_bls_update.py`: it reads `https://www.blsdb.de/download` and
  the zip's `HEAD`; if the page links another zip file, cites another DOI, or our zip
  is gone or changed size since the values in `meta` of the committed `bls.db`, it
  **opens an issue** ("New BLS version available"), once while one is open. A failing
  check fails the run, which GitHub reports to the repo owner. It does not rebuild automatically: a new version can
  rename columns or change values, which needs the change report and an eval run.
- Refresh procedure (in `release-and-assets.md`): run `build_bls.py`, read the change
  report, check the errata PDF, run the eval and `flutter test`, bump
  `_blsAssetVersion`, update the citation version in D.

### CR-11-F — App version in the app

Goal: any screenshot of Settings shows which build it is.

- Settings: last line of the list, small and muted:
  `Platewise 1.1.0 (2) · BLS 4.0`. Version and build number come from the
  installed package (`package_info_plus`), so they are always the real ones; the BLS
  version comes from `meta` in `bls.db`.
- The same line on the Data sources screen (D) and at the top of the backup/CSV
  export file header, so shared files carry it too. (Export header only if the
  format has a comment/metadata slot; no change to the CSV columns.)
- Long-press the line copies it to the clipboard ("Version copied").
- `pubspec.yaml` `version:` is still `1.0.0+1` and was never bumped, so the line
  alone would not tell builds apart. Rule from now on: bump the build number
  (`+N`) for every build handed to someone, and the version for user-visible
  changes. This CR bumps to `1.1.0+2`. Documented in `release-and-assets.md`.
- Tests: `PackageInfo.setMockInitialValues` in widget tests and the help stills.

---

## Out of scope

- **Recipe catalogue.** BLS has no recipes. If wanted later, the only cleanly licensed
  option found is Wikibooks Cookbook (CC BY-SA); separate CR.
- Micronutrients, sugar, salt, fibre display. The build keeps fibre for later; adding
  more is a script change.
- A server/API. Everything stays offline in the app.

## Order and effort

A (+ F) → B → C → D → E. A, D and F are small; B is the main work (matcher + eval);
C is small once A exists; E is one workflow file.
