# Change Request 08 — Unit settings: weight, energy, length, kitchen measures

## Context

Since CR-06/07 the app stores and shows everything in **grams**, **kcal** and **cm**
(utensil lengths). This CR adds a **Units** section to Settings so users can choose how
values are *shown and entered*. It also adds optional kitchen measures (pcs, tbsp,
cup …) for recipe ingredients and fridge items.

**Storage invariant (non-negotiable):** the database, models, Gemini prompts and all
calculations keep using **grams, kcal and cm**. Units are a presentation/input layer
only. No stored value is ever converted in place.

Sub-requests:

- **CR-08-A** — Units core: preferences + pure conversion/formatting layer · raised 2026-12-27
- **CR-08-B** — Apply display units app-wide (weight, energy, length) · raised 2026-12-27
- **CR-08-C** — Kitchen measures for recipe ingredients and fridge items · raised 2026-12-27

---

### CR-08-A — Units core

#### A.1 — Preferences (SharedPreferences, next to `daily_goal`)

| Key | Values | Default |
|---|---|---|
| `unit_weight` | `metric` (g/kg) · `imperial` (oz/lb) | `metric` |
| `unit_energy` | `kcal` · `kj` | `kcal` |
| `unit_length` | `cm` · `in` | follows `unit_weight` |
| `unit_kitchen_measures` | `off` (grams only) · `on` | `off` |

Settings screen: new **Units** section with segmented buttons for each, plus a live
preview line ("350 g · 512 kcal" → "12.3 oz · 2142 kJ").

#### A.2 — `lib/core/units/` (pure Dart, Flutter-free, fully unit tested)

- `UnitPrefs` (immutable), exposed by a Riverpod `unitPrefsProvider` that rebuilds
  listeners on change.
- `UnitFormatter`:
  - `weight(double grams, {Precision p})` → `"350 g"`, `"1.2 kg"` (≥ 1000 g),
    `"12.3 oz"`, `"1 lb 4 oz"` (≥ 16 oz, list views) or `"20.0 oz"` (editors).
  - `energy(double kcal)` → `"512 kcal"` / `"2142 kJ"` (1 kcal = 4.184 kJ, rounded
    to whole numbers).
  - `energyDensity(double kcalPer100g)` → `"/100 g"` stays per 100 g in metric; in
    imperial shows `"per oz"` (×0.2835 / 100 g).
  - `length(double cm)` → `"18.5 cm"` / `"7.3 in"`.
  - Locale-aware decimal separator (de: comma) via `intl` `NumberFormat`.
- `UnitParser`: inverse of each formatter for input fields (`"12,5"` in de locale,
  `"1 lb 4 oz"`, `"20oz"`). It is the single place that converts user input back to
  the canonical unit. `DecimalInputFormatter` stays a character filter.
- Conversions: 1 oz = 28.349523125 g, 1 lb = 16 oz, 1 in = 2.54 cm, 1 kcal = 4.184 kJ.
  **Round-trip rule:** parsing the formatted value of x must give back x within
  display precision, so values never drift when a field is opened and saved
  without edits. Editors keep the canonical value and re-parse only fields the user
  actually changed.

**Effort:** small–medium.

---

### CR-08-B — Apply display units app-wide

#### B.1 — Strings

ARB messages currently embed units, e.g. `"{kcal} kcal/100g · {g} g"`,
`"Yield: {g} g"`, `"{kcal} kcal/100g"` (~36 strings in `app_en.arb` mention `kcal` or
`{g} g`). They are changed to take **preformatted String placeholders**
(`"{energyDensity} · {weight}"`, `"Yield: {weight}"`). Both `app_en.arb` and
`app_de.arb` are updated. `docs/l10n-extraction-status.md` is updated.

#### B.2 — Surfaces to convert

| Area | Files (indicative) |
|---|---|
| Analysis results & ingredient editing | `features/results/results_screen.dart`, `ingredient_card.dart` |
| History & meal detail/edit | `features/history/*` |
| Insights (daily totals, averages, goal line) | `features/insights/insights_screen.dart` |
| Total banner | `widgets/total_banner.dart` |
| Barcode result & meal builder | `features/barcode/*` (per-100g label values stay "per 100 g" in metric) |
| Cooked dishes, log portion slider | `features/dishes/*`: slider step 5 g ↔ 0.25 oz, range adjusted |
| Recipes / import review / cook mode | `features/cookbook/*` |
| Fridge | `features/fridge/*` |
| Settings | daily goal shown/entered in kcal or kJ; utensil lengths in cm or in |

Macros (protein/carbs/fat) stay in **grams** in both systems, as on nutrition labels.

#### B.3 — Gemini and data sources

Unaffected. Prompts receive cm and return grams/kcal. OFF values are stored in kcal
(the v9 kJ fix stays). Conversion happens only at display.

**Effort:** medium (wide but mechanical; the string placeholder change is most of it).

---

### CR-08-C — Kitchen measures (recipes and fridge)

Only active when `unit_kitchen_measures = on`. With it off, everything behaves as in
CR-06/07 (grams only).

#### C.1 — Schema (next free version after CR-07: v13)

```sql
ALTER TABLE cookbook_ingredients ADD COLUMN display_unit   TEXT;  -- pcs|tbsp|tsp|cup|ml|pinch|null(=weight)
ALTER TABLE cookbook_ingredients ADD COLUMN display_amount REAL;
ALTER TABLE cookbook_ingredients ADD COLUMN grams_per_unit REAL;  -- resolved conversion used
ALTER TABLE pantry_items         ADD COLUMN display_unit   TEXT;
ALTER TABLE pantry_items         ADD COLUMN display_amount REAL;
ALTER TABLE pantry_items         ADD COLUMN grams_per_unit REAL;
```

`grams` / `quantity_g` remain the source of truth:
`grams = display_amount × grams_per_unit`. If the user edits grams directly, the
display unit is cleared (falls back to weight display).

#### C.2 — Conversion data

- Bundled asset `assets/data/kitchen_measures.json`:
  - volume units in ml: tsp 5, tbsp 15, cup 240 (metric cup 250, chosen by locale), ml 1;
  - densities g/ml by keyword (water/milk 1.03, oil 0.92, flour 0.53, sugar 0.85,
    rice 0.85, honey 1.42 …), en + de keywords;
  - piece weights by keyword (egg 50 g, onion 110 g, garlic clove 4 g, lemon 100 g,
    tomato 120 g, carrot 70 g …).
- Resolution order for `grams_per_unit`: user override for this ingredient → keyword
  table (matched via the CR-07 `normalise()`/synonyms) → ask the user (amount field
  plus a "1 {unit} ≈ __ g" field). No silent guessing: unresolved conversions block
  save until filled.
- **Imports (CR-06-C):** the normalise step already returns grams. With kitchen
  measures on, the Gemini schema also returns `display_amount` + `display_unit`
  parsed from `original_text`, so "2 eggs" displays as "2 pcs (100 g)".

#### C.3 — UI

- Ingredient row (recipe editor, import review, fridge edit): amount field + unit
  dropdown (`g`/`oz` per weight setting, `pcs`, `tsp`, `tbsp`, `cup`, `ml`, `pinch`).
  Grams equivalent shown underneath in small text ("≈ 100 g").
- Recipe detail / cook mode: "2 pcs eggs" with the weight in secondary text. The
  servings scaler scales `display_amount` (pieces rounded to ½, spoons to ¼).
- Totals and kcal always computed from grams.

**Effort:** medium–large.

---

## Migration summary

| Version | Change |
|---|---|
| — | A/B: SharedPreferences only, no schema change |
| v13 | C: `display_unit`, `display_amount`, `grams_per_unit` on `cookbook_ingredients` and `pantry_items` |

## Dependencies

`intl` (already used by flutter_localizations / gen-l10n) for number formatting.
Nothing new.

## Edge cases

- Switching units while an editor is open → the editor reformats from the canonical
  value it holds and loses no precision.
- Backup restored on a device with other unit settings → no effect on data. Units are
  device preferences and are not part of the backup.
- kJ goal entry: stored as kcal (`daily_goal` stays kcal), rounded to the nearest kcal.
- Insights axis labels and goal line follow the energy unit.

## Implementation order (suggested)

1. A: core + tests (round-trip property tests).
2. B: ARB placeholder refactor, then screen by screen.
3. C: schema, measures asset, editor UI, import schema extension.

## Implementation status

2026-12-27:

| Part | Status |
|---|---|
| CR-08-A units core | **Done.** `lib/core/units/units.dart` (`UnitPrefs`, `UnitFormatter`, `UnitParser`, pure Dart), `unit_prefs_provider.dart` (read in `main` before the first frame), `unit_scope.dart` (`context.units`, and the `UnitFields` mixin that refills editor fields from canonical values when units or locale change). Settings → Units with a live preview. |
| CR-08-B app-wide | **Done.** Unit-bearing ARB messages take preformatted `String` placeholders; pure unit messages were removed. Converted: results, history (rows, day bar, meal detail), insights, total banner, capture (utensil lengths), barcode result/manual entry/meal builder, cooked dishes (detail, editor, log portion), recipes (list, detail, editor, log serving), cook mode, fridge (list, edit sheet, photo review, What can I cook?, after-cooking sheet), settings (daily goal in kcal or kJ, utensil lengths in cm or in). |
| CR-08-C kitchen measures | **Done.** Schema v13; `assets/data/kitchen_measures.json` + `kitchen_measures.dart` (resolver through the CR-07 synonyms, most specific key wins, no guessing); recipe editor and fridge edit sheet get an amount + unit picker with a "1 tbsp ≈ __ g" field, and unresolved measures block saving; recipe detail and cook mode show "2 pcs" with the weight below, and the servings scaler rounds measures (pieces ½, spoons and cups ¼) while grams stay exact; imports ask Gemini for `display_amount` / `display_unit` when the setting is on. |

Deviations and decisions:

- Metric weights from 1000 g show as kg ("1.2 kg") in lists; editors always use g (or oz).
- Energy densities follow both settings: kcal/100 g, kJ/100 g, kcal/oz or kJ/oz. The barcode nutrition table and the product's energy field stay **per 100 g** in every system (that is how labels print it); only the energy unit changes there.
- There is no portion slider; the +/− steps are 25 g ↔ 1 oz (log portion) and 10 g ↔ ½ oz (ingredients, barcode amounts).
- `DecimalInputFormatter` now accepts "," as well as "."; all fields are read with `UnitParser`, so "12,5" works in every locale.
- The fridge quick list also understands oz and lb.
- Fridge items store `display_unit` and `grams_per_unit`; `display_amount` is always written as `quantity_g / grams_per_unit`, so merges and the after-cooking update keep it right. Measures are set in the edit sheet; quick list, photo scan and barcodes add grams.
- Choosing a unit keeps the weight: 120 g of eggs becomes 2.4 pcs, not a rounded 2.5 (which would change the calories).
- With the setting off, stored measures are kept but hidden; typing a weight then clears the row's measure (C.1).
- Cups: 240 ml for the United States and plain English, the 250 ml metric cup for other locales.
- The History weekly chart has no numeric axis, so nothing there needed converting. The CSV export stays in grams and kcal.

Tests: `units_test.dart` (formatting, parsing, round-trip property tests over 500 random values per setting and locale, no drift on re-save, Settings › Units), `units_screens_test.dart` (dish detail/editor in oz and kJ, unedited save keeps grams, typing oz, switching units with an editor open, History and daily goal in kJ, German decimal commas), `kitchen_measures_test.dart` (resolver, scaling), `kitchen_measures_screens_test.dart` (scaling and storage, import request and parsing, recipe detail, recipe editor incl. blocked save, fridge sheet), `pantry_repository_test.dart` (v12 → v13 upgrade, measure through merges and usage).

Still to check by hand on a device: imperial and kJ across the app, German number entry, kitchen measures in the recipe editor and fridge sheet, and an import with kitchen measures on.
