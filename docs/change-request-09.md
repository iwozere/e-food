# Change Request 09 — Rename the app: ForkScale → Platewise

## Context

"ForkScale" / `fork_scale` was a working name. The release name is **Platewise**
(decided 2026-12-27). The app has **not been published** to any store, so the
application IDs can still change freely. They become permanent at the first store
upload, which is why this CR is implemented **before CR-06/07/08**.

Sub-requests:

- **CR-09-A** — User-visible name, platform IDs, Dart package, repo folder · raised 2026-12-27
- **CR-09-B** — Data continuity: database file name, backup restore across the old and
  new app, photo path rebasing · raised 2026-12-27

---

### CR-09-A — Names and identifiers

| Item | Old | New |
|---|---|---|
| Display name (launcher, home screen) | `fork_scale` (Android label), `Fork Scale` (iOS) | **Platewise** |
| `appTitle` (en/de ARB) and copy mentioning the app | ForkScale | Platewise |
| iOS camera / photo-library usage strings | "ForkScale uses…" | "Platewise uses…" |
| Android `applicationId` + `namespace` | `com.forkscale.fork_scale` | `app.platewise` |
| Kotlin package / folder | `com.forkscale.fork_scale` | `app.platewise` (`kotlin/app/platewise/MainActivity.kt`) |
| iOS `PRODUCT_BUNDLE_IDENTIFIER` | `com.forkscale.forkScale` (+ `.RunnerTests`) | `app.platewise` (+ `.RunnerTests`) |
| iOS `CFBundleName` | `fork_scale` | `Platewise` |
| Dart package (`pubspec.yaml` `name`) | `fork_scale` | `platewise` |
| `package:` imports (tests, `tool/eval`) | `package:fork_scale/…` | `package:platewise/…` |
| Root widget | `ForkScaleApp` | `PlatewiseApp` |
| Repo folder of the Flutter app | `fork_scale/` | `platewise/` |
| CI `working-directory` | `fork_scale` | `platewise` |
| Backup zip name / share subject | `forkscale_backup_*.zip`, "ForkScale backup" | `platewise_backup_*.zip`, "Platewise backup" |
| CSV export name / share subject | `forkscale_*.csv`, "ForkScale meal history" | `platewise_*.csv`, "Platewise meal history" |
| Open Food Facts User-Agent | `ForkScale/1.0 (forkscale@example.com)` | `Platewise/1.0 (platewise@example.com)` |
| READMEs, tool scripts, eval harness headers | ForkScale | Platewise |

**ID choice:** `app.platewise` follows reverse-DNS for the `platewise.app` domain.
Until the first store upload the ID can still change. Before uploading, either
register that domain, or switch to an ID under a domain you own (one-line change in
`build.gradle.kts` and the Xcode project).

**Historical docs** (`docs/change-request-0*.md`, reviews, implementation logs) keep
"ForkScale" as written. They are records. `docs/architecture-decisions.md` and
`docs/roadmap.md` get a note about the rename.

The app icon (fork + knife flanking a plate) still fits the name and stays.

---

### CR-09-B — Data continuity

Changing the application ID makes Platewise a **different app** to the OS: it gets a
new, empty sandbox. The old dev install keeps its data. The migration path is the
existing backup feature: *Settings → Create backup* in the old app, install
Platewise, *Settings → Restore backup*.

#### B.1 — Database file name

- `fork_scale.db` → `platewise.db`, defined once as `AppDatabase.dbFileName`
  (plus `AppDatabase.legacyDbFileName = 'fork_scale.db'`). The four hard-coded uses
  (`app_database.dart`, `backup_service.dart`, `settings_screen.dart` ×2) reference
  the constant.

#### B.2 — Restore accepts old backups

- After extraction, if the archive contained `fork_scale.db`, it is renamed to
  `platewise.db` (replacing any existing file; WAL sidecars of both names deleted
  before extraction).
- New backups contain `platewise.db`.

#### B.3 — Photo path rebasing (fixes cross-app restore and iOS container moves)

`meals.photo_path` and `recipes.photo_path` store **absolute** paths into the app's
documents directory. They break when:

1. a backup is restored into another sandbox (exactly the ForkScale → Platewise
   path), and
2. iOS moves the app container (its path contains a UUID that can change on
   reinstall/restore).

Fix: `AppDatabase.rebasePhotoPaths(String docsPath)` rewrites every
`photo_path` that contains `/meal_photos/` but does not start with the current
documents path to `<docsPath>/meal_photos/<file>`. One `UPDATE` per table, run:

- after every database open (cheap: matches nothing in the normal case), and
- implicitly after a restore (the restore closes the DB; the next open rebases).

Empty `photo_path` values (recipe-portion meals) are untouched. Later tables with
photos (CR-06 `cookbook_recipes`) are added to the same helper.

Long-term alternative (not in this CR): store paths relative to the documents
directory. Rebasing gives the same robustness without migrating every reader.

---

## Files touched

`pubspec.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`,
`android/app/src/main/kotlin/**/MainActivity.kt` (moved), `ios/Runner.xcodeproj/project.pbxproj`,
`ios/Runner/Info.plist`, `lib/main.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_de.arb`
(+ regenerated `app_localizations*.dart`), `lib/core/database/app_database.dart`,
`lib/core/database/meals_repository.dart`, `lib/core/services/backup_service.dart`,
`lib/core/services/open_food_facts_service.dart`, `lib/features/settings/settings_screen.dart`,
tests importing `package:fork_scale` / using `ForkScaleApp` / `fork_scale.db`,
`tool/eval/*`, `tool/build_sfcd.py`, `scripts/build_app_icon.py`, READMEs,
`.github/workflows/flutter-ci.yml`, plus the folder move `fork_scale/` → `platewise/`.

## Tests

- Restore of an archive containing `fork_scale.db` yields `platewise.db`.
- `rebasePhotoPaths`: a foreign absolute path is rewritten, a current path is
  unchanged, an empty path is unchanged, and both tables are covered.
- Full `flutter analyze` + `flutter test` after the package rename.

## Manual verification (device)

1. Old ForkScale app → create a backup.
2. Install Platewise (side by side, different ID) → restore → history, photos,
   cooked dishes and settings-independent data are present.
3. Uninstall the old app once verified.

Note: SharedPreferences (Gemini key, utensil lengths, daily goal) are **not** in the
backup and must be re-entered once in Platewise.

## Implementation status

Done 2026-12-27: all of CR-09-A and CR-09-B. `flutter analyze` clean, 127 tests pass, Android debug APK builds. Still to verify by hand on a device: back up from ForkScale, restore in Platewise.
