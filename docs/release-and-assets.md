# Release & bundled-asset runbook

Covers the operational items from review §7 (T4.8): versioning before store
submission, and how to regenerate the bundled nutrition databases.

## Versioning convention

`pubspec.yaml` `version:` is `<marketing>+<build>` (e.g. `1.0.0+1`), which Flutter
maps to iOS `CFBundleShortVersionString`/`CFBundleVersion` and Android
`versionName`/`versionCode`.

Rules before each store submission:

- **Build number (`+N`)** — increment on **every** upload to TestFlight / Play
  (stores reject duplicate build numbers). Never reuse.
- **Marketing version (`x.y.z`)** — semver:
  - patch `z` — bug-fix-only release;
  - minor `y` — new user-facing feature (e.g. a new tab), backward compatible;
  - major `x` — large redesign or a breaking data migration.
- **Builds handed to anyone** (testers, friends, an APK you send round) also get a
  new build number, even without a store upload. Settings shows
  `Platewise <x.y.z> (<N>) · BLS <v>` at the bottom (CR-11-F), so a screenshot
  identifies the build only if `+N` was bumped.
- Tag the commit `v<x.y.z>+<N>` so a build is traceable to source.
- A DB schema bump (`AppDatabase` `version`) must ship in at least a **minor**
  release and have a tested `onUpgrade` path.

## Bundled nutrition databases

Three read-only SQLite assets ship in the APK/IPA (`pubspec.yaml` → `assets:`):

| Asset | Source | Built by |
|---|---|---|
| `assets/db/usda_nutrition.db` | USDA FoodData Central SR Legacy | `scripts/build_usda_db.py` |
| `assets/db/sfcd.db` | Swiss Food Composition Database (German) | `tool/build_sfcd.py` (ADR-007) |
| `assets/db/bls.db` | German nutrient database BLS, Max Rubner-Institut (CC BY 4.0) | `tool/build_bls.py` (ADR-015) |

### Regenerate USDA

```bash
cd platewise
pip install requests          # one-time
python scripts/build_usda_db.py
```

Downloads the SR Legacy JSON, extracts energy + macros, writes the DB. Commit
the regenerated `assets/db/usda_nutrition.db`.

### Regenerate SFCD

```bash
cd platewise
python tool/build_sfcd.py     # see ADR-007 for the source spreadsheet
```

### Regenerate BLS

```bash
cd platewise
pip install openpyxl          # one-time
python tool/build_bls.py      # or: --zip BLS_x_y_....zip
```

Refresh when the MRI publishes a new version (https://www.blsdb.de/bls; the
update check `.github/workflows/bls-check.yml` opens an issue; run
`python tool/check_bls_update.py` to check by hand):

1. Update `DOWNLOAD_URL` (and `DOI`) in `tool/build_bls.py` if the file name or
   DOI changed (see https://www.blsdb.de/download).
2. Run the script and read its change report (foods added/removed, kcal changes
   over 10 %).
3. Check the errata PDF on https://www.blsdb.de/bls for corrections not yet in
   the data file.
4. Run `flutter test` and the eval (`tool/eval/`), compare the match rate.
5. Bump `_blsAssetVersion` in `lib/core/database/app_database.dart`, so installed
   apps replace their copy, and commit `assets/db/bls.db`.

The attribution text in the app comes from `meta.citation` in the file.

### Size impact (track before release)

The USDA DB dominates download size (~30 MB uncompressed; the full SR Legacy set
is the bulk of it). Before a store build:

- Check the asset sizes: `ls -lh platewise/assets/db/`.
- Android: prefer an **app bundle (.aab)**; the asset is not split by ABI, so it
  lands in the base module. Watch the Play "download size" estimate.
- iOS: the asset counts against the IPA / App Thinning size.
- If size becomes a problem, the options (not yet needed) are: trim USDA to the
  foods the LLM actually names, ship a slimmer seed DB and fetch the full set on
  first run, or compress and inflate on first launch.

> The eval harness (`tool/eval/`) measures accuracy; if a trimmed DB is ever
> shipped, re-run it (T1.1) to confirm USDA-match coverage didn't regress.
