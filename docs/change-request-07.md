# Change Request 07 — Fridge: product inventory and "What can I cook?"

## Context

Depends on **CR-06** (Kitchen tab, Recipes/cookbook, recipe import pipeline).

The user wants recipe suggestions based on what is actually at home. Products get in
by three routes: an AI scan of a fridge or shelf photo, manual entry, and barcode
scans. Suggestions come from the user's own cookbook first, then from AI-generated
ideas that can be saved to the cookbook.

Sub-requests:

- **CR-07-A** — Fridge inventory: model and list (Kitchen › Fridge segment) · raised 2026-12-27
- **CR-07-B** — Adding products: photo scan (AI) · manual / quick list · barcode
  (continuous) · raised 2026-12-27
- **CR-07-C** — "What can I cook?": match against the cookbook + AI suggestions ·
  raised 2026-12-27
- **CR-07-D** — Deduct used products after cooking · raised 2026-12-27

Out of scope: shopping list (roadmap), receipt scanning, expiry-date OCR, sharing
the fridge between household members.

---

### CR-07-A — Fridge inventory

#### A.1 — Schema (migration v10 → v11)

```sql
CREATE TABLE pantry_items (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  name             TEXT NOT NULL,          -- as shown, e.g. "Greek yoghurt"
  match_key        TEXT NOT NULL,          -- normalised, for matching (A.3)
  quantity_g       REAL,                   -- null = "have some, amount unknown"
  location         TEXT NOT NULL DEFAULT 'fridge', -- fridge|freezer|pantry
  source           TEXT NOT NULL,          -- photo|manual|barcode
  barcode          TEXT REFERENCES cached_products(barcode),
  kcal_per_100g    REAL,
  protein_per_100g REAL,
  carbs_per_100g   REAL,
  fat_per_100g     REAL,
  expires_on       INTEGER,                -- optional, entered manually
  added_at         INTEGER NOT NULL,
  updated_at       INTEGER NOT NULL
);
CREATE INDEX idx_pantry_match ON pantry_items(match_key);
```

Grams only (CR-06 decision); CR-08 adds unit display. Staples (salt, pepper, oil,
water, sugar, flour) are **not** stored as items. They are a list in Settings, see C.1.

#### A.2 — Kitchen › Fridge segment

- Grouped by location (Fridge · Freezer · Pantry), sorted by expiry ascending, then
  name.
- Row: name, quantity ("250 g" or "some"), expiry badge (red ≤ 1 day, amber ≤ 3 days).
- Swipe left to delete, tap to edit (name, grams, location, expiry).
- Multi-select mode → *Delete* / *Move to…* / *Find recipes with these*.
- Primary button **"What can I cook?"** (CR-07-C). FAB **"+"** → *Scan photo* ·
  *Scan barcodes* · *Type products*.
- Empty state explains the three ways to add products.

#### A.3 — Normalised matching key

`match_key = normalise(name)`: lowercase, strip diacritics (ä→a, é→e), strip
quantities and brand-like tokens, simple singularisation (en: trailing *s/es*;
de: common plural endings), then a synonym map (`core/services/food_synonyms.dart`,
en + de, e.g. *Rüebli/Karotte/carrot*, *Rahm/Sahne/cream*, *Peperoni/bell pepper*).
Seed the map from `usda_aliases.dart` where it overlaps. The same function runs on
cookbook ingredient names when matching (C.2). Pure Dart, unit tested.

Adding an item whose `match_key` already exists **merges** it (quantities add up when
both are known), unless the barcodes differ.

---

### CR-07-B — Adding products

#### B.1 — Photo scan (AI)

- One or more photos (open fridge, shelf, groceries on the table), up to 4.
- New Gemini vision prompt `pantry_scan_prompt.dart` (Flutter-free, same pattern as
  `gemini_prompt.dart`). Response schema:
  `items: [{name, name_de?, estimated_g?, location_hint, confidence: high|medium|low}]`.
  It does **not** reuse the calorie-analysis prompt: no utensil scale, no portion maths.
- Packaged goods: ask for the product type ("milk", "butter"), not brand text.
- **Review list** before anything is saved: each detected item has a checkbox
  (pre-checked for high/medium confidence, unchecked for low), editable name and
  optional grams. Items already in the fridge show "already in fridge" and default to
  unchecked. *Add selected*.
- Kcal/macros are optional for fridge items. They are filled from SFCD/USDA lookup in
  the background when there is a confident match (reuse the existing services). They
  are not needed for matching.

#### B.2 — Manual / quick list

- Single field with SFCD autocomplete (reuse the shared ingredient picker from CR-06-B
  in a "pantry" mode: grams optional).
- **Quick list:** a multiline field accepting `"eggs, 2 tomatoes, 500g Hackfleisch,
  feta"` (comma or newline separated). It is parsed locally for simple
  `"<number>g <name>"` patterns. Otherwise each line is taken as a name with unknown
  quantity. Gemini is not needed here.

#### B.3 — Barcode (continuous)

- Opens `BarcodeScannerScreen` in a new **continuous mode**: each successful scan
  looks up OFF (cache first, as today), shows a toast "Added: {product}", and keeps
  the camera open. Done button returns to the list.
- The product name comes from `CachedProduct`. Quantity is prefilled from the OFF
  `product_quantity` when available, otherwise left unknown. Kcal and macros come from
  OFF.
- Unknown barcode: add as "Unknown product {code}" with an edit prompt, or skip
  (user setting in the scan sheet).

**Effort (B total):** medium.

---

### CR-07-C — "What can I cook?"

#### C.1 — Request screen

- **Ingredients.** All fridge items by default. Tap to toggle, long-press to **pin as
  must-use** (expiring items ≤ 2 days are pre-pinned).
- **Filters:** servings (default from last use), max kcal per serving (presets:
  *fits my remaining kcal today* if a daily goal is set, otherwise free value), max
  total time, meal type (reuse `MealTypeSelector`), dietary flags (vegetarian, vegan,
  no pork, gluten-free: persisted in Settings).
- **Staples assumed available:** Settings → Kitchen → "Staples I always have"
  (default: salt, pepper, oil, butter, sugar, flour, water, vinegar). Editable chips.

#### C.2 — Results: from your cookbook (local, offline, instant)

For each cookbook recipe:

```
required   = non-optional ingredients whose match_key is not a staple
have       = required ∩ fridge (by match_key)
coverage   = |have| / |required|
score      = coverage
           + 0.15 × (pinned items used) 
           − penalty if kcal/serving > filter
```

- Show recipes with coverage ≥ 50 %, best first. Each card shows "You have 6 of 8",
  missing items as chips, and kcal per serving.
- Quantity-aware check (when both sides have grams): mark "not enough" when the fridge
  amount is < 70 % of the scaled requirement. It is informative only and does not
  exclude the recipe.

#### C.3 — Results: new ideas (Gemini)

- Button **"Get new ideas"** (explicit, since it costs a Gemini call and needs network).
- One Gemini text call. Input: selected item names (+ grams when known), pinned items,
  staples, filters, servings, UI language. Output schema: **the same
  `ImportedRecipe` schema as CR-06-C**, 3–5 recipes, ingredients already in grams,
  each ingredient flagged `from_fridge: bool`, plus a one-line description.
- Results go through the **CR-06 normalise/enrich pipeline** (SFCD/USDA lookup), so
  kcal per serving uses database values, not AI guesses, where possible.
- Each idea card offers *Save to cookbook* (opens the CR-06 Import Review screen with
  `source_kind = 'ai'`), *Cook now* (save + "Cook this"), or dismiss.
- Prompt rule: use mainly the selected items; at most 2 non-staple items not in the
  fridge, listed as missing.

#### C.4 — Optional: find real recipes on the web (later phase)

Use Gemini with Google Search grounding to return 3–5 real recipe URLs for the selected
items. Each URL is then imported through the CR-06-C URL path. Deferred: grounding
pricing/quota and result quality need a spike first.

**Effort (C total):** medium–large.

---

### CR-07-D — Deduct used products after cooking

- When a Cooked dish is saved from "Cook this" (CR-06-B.7), show a sheet: *"Update
  your fridge?"*. It lists the ingredients that matched fridge items:
  - item with known grams → new quantity = old − used (≤ 0 → remove), editable;
  - item with unknown grams → *Used up* / *Still have some*.
- Default on, with "Don't ask again" (Settings → Kitchen → *Update fridge after
  cooking*).

**Effort:** small.

---

## DB migration summary

| Version | Change |
|---|---|
| v11 | `pantry_items` + `idx_pantry_match` |

Settings (existing settings store, not SQLite): `pantryStaples: List<String>`,
`dietaryFlags: Set<String>`, `pantryAutoDeduct: bool`, `unknownBarcodeBehaviour`.

## Files touched

| Area | Files |
|---|---|
| New | `models/pantry_item.dart`, `core/database/pantry_repository.dart`, `core/services/food_synonyms.dart`, `core/services/pantry_scan_prompt.dart`, `core/services/pantry_scan_service.dart`, `core/services/recipe_suggest_prompt.dart`, `features/fridge/*` (list, scan review, quick list, what-can-i-cook, results) |
| Changed | `features/kitchen/kitchen_screen.dart` (third segment), `features/barcode/barcode_scanner_screen.dart` (continuous mode), `features/dishes/dish_editor_screen.dart` (deduct sheet), `features/settings/settings_screen.dart` (Kitchen section), `core/database/app_database.dart` (v11), ARB files |

## Dependencies

None new (Gemini via `http`, scanner, SFCD/USDA/OFF services already present).

## Error handling / edge cases

- The photo scan finds nothing → "No food recognised. Try a closer, well-lit photo."
- No Gemini key → photo scan and "new ideas" are disabled with an explanation; manual,
  barcode and cookbook matching work fully offline.
- Empty cookbook → the cookbook results section shows "Save or import recipes to see
  matches here" and highlights "Get new ideas".
- Duplicate scan of the same barcode in continuous mode within 3 s → ignored (debounce).
- German vs English names (SFCD German, USDA English, Gemini in UI language) are
  handled by the synonym map. Unmatched pairs simply count as "missing", which is
  safe. Matching misses can be reported via a "this is the same as…" action that
  appends to a user synonym table (`pantry_synonyms`, later).

## Implementation order (suggested)

1. A: model, migration, Fridge list, manual add + quick list.
2. B.3: continuous barcode scanning.
3. C.1 + C.2: request screen and cookbook matching (offline, testable).
4. B.1: photo scan.
5. C.3: Gemini ideas via the CR-06 pipeline.
6. D: deduct after cooking.
7. (later) C.4 web search spike.

Tests: `normalise()`/synonyms, merge rules, coverage scoring fixtures, quick-list
parser, scan/suggest response parsing, migration v10→v11.

## Implementation status

Not started.
