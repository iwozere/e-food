# Change Request 10 — Help: one HTML source for the website and the app

## Context

Platewise has grown (photo estimate, barcode, Cooked dishes, Cookbook with import and
cook mode, Fridge with recipe finder, History, Insights, Units). There is no help yet.
This CR adds a **Help** guide that explains each menu item, with short animations.

Decisions (2026-12-27):

- **One source:** plain HTML/CSS in the repo. The same files are published on
  **GitHub Pages** and bundled into the app, which shows them **offline**.
- **Platforms:** Android and iOS.
- **Languages:** en and de, like the app.
- **Media:** animated **WebP** loops for workflows, annotated static PNG screenshots
  for screens where nothing moves. No GIF (256 colours, 5–10× larger).
- **Recordings are scripted:** integration tests drive the app with demo data and
  canned AI answers; a host script records the screen and converts it with ffmpeg.

Sub-requests:

- **CR-10-A** — Help pages, in-app viewer, GitHub Pages deploy (static screenshots) · raised 2026-12-27
- **CR-10-B** — Scripted capture pipeline and animated WebP clips · raised 2026-12-27

---

### CR-10-A — Help pages, viewer, deploy

#### A.1 — Source layout

Flutter assets must live inside the package, so the source sits in `platewise/help/`:

```
platewise/help/
  index.html              language picker / redirect (website only)
  en/index.html           one page per language, one <section id> per topic
  de/index.html
  assets/help.css         light + dark, system font stack, max-width ~720 px
  assets/help.js          ~50 lines, no framework (see A.3)
  media/en/*.webp|png     captured in the en locale
  media/de/*.webp|png     captured in the de locale
  media/*.png             language-neutral images (icons, diagrams)
```

- One long page per language with anchors keeps the in-app viewer simple (no page
  navigation) and still gives the website deep links (`…/en/#fridge`).
- All links are relative, so the folder works from `file`/asset URLs and from Pages.
- No external fonts, scripts or trackers: the page must work offline and must not
  phone home from inside the app.

#### A.2 — Topics (section ids are a contract with the app)

| id | Covers |
|---|---|
| `start` | What Platewise does; the fork/knife as scale; first launch, API key |
| `capture` | Photo estimate: taking the photo, utensil, results, correcting ingredients, logging |
| `barcode` | Barcode scan, product result, barcode meal builder |
| `kitchen` | Overview of the Kitchen tab |
| `cookbook` | Recipes: manual entry, import from URL / photo / text, scaling servings |
| `cookmode` | Cook mode: steps, timers, screen stays on, logging servings |
| `dishes` | Cooked dishes: create, weigh the pot, log a portion |
| `fridge` | Fridge: add by hand, barcode, photo scan; recipe finder |
| `history` | Log/History: day view, editing and deleting entries |
| `insights` | Insights: charts, daily goal |
| `settings` | Capture settings, daily goal, AI model and key, storage, backup/restore |
| `units` | Units: weight, energy, length, kitchen measures |
| `privacy` | What is sent to Gemini and what stays on the phone |
| `faq` | Common problems (no key, poor estimate, offline, scanner permissions) |

Each section: a short intro, numbered steps, one clip or screenshot, and tips.
Media rules:

- `<img src="../media/en/fridge-scan.webp" width="360" height="780" alt="…"
  loading="lazy">`. Width and height are fixed to avoid layout shift; alt text is
  required.
- A caption under every clip says what it shows.
- `prefers-reduced-motion: reduce` → the page shows the still poster
  (`fridge-scan.png`, the first frame) and a "Play" button instead of the loop.

#### A.3 — `help.js`

- Theme: `data-theme` on `<html>` from `?theme=light|dark`, else
  `prefers-color-scheme`.
- Section: scrolls to `location.hash`, or to the section given to `Help.open(id)`.
- `Help.open(section, theme)` is exposed for the app (see A.4).
- Website only (`index.html`): redirects to `de/` when `navigator.language` starts
  with `de`, else `en/`; manual links to both remain visible.

#### A.4 — In-app viewer

- New dependency: **`webview_flutter`** (Android WebView / iOS WKWebView).
- `pubspec.yaml` assets: `help/en/`, `help/de/`, `help/assets/`, `help/media/`,
  `help/media/en/`, `help/media/de/`. `help/index.html` is website-only and not bundled.
- `lib/features/help/help_screen.dart`, route `/help?section=<id>`:
  - `controller.loadFlutterAsset('help/<lang>/index.html')`, where lang comes from
    the app locale (`de` → de, everything else → en).
  - On `onPageFinished`, runs `Help.open('<id>', '<light|dark>')`. Fragments and
    query strings aren't reliable with asset URLs on both platforms, so the app
    calls the JS function instead.
  - `NavigationDelegate`: asset/file URLs stay in the WebView; any `http(s)` link
    is prevented and opened externally with `url_launcher`.
  - JavaScript enabled (needed for `Help.open`); no JS channels: the page never
    calls back into the app.
  - App bar: title "Help", back button; a menu item "Open in browser" that opens
    the Pages URL of the same section.
- `HelpSection` enum in Dart mirrors the ids in A.2.
- Entry points:
  - Settings: new "Help" tile at the top of the list.
  - A `HelpButton(section)` (`Icons.help_outline`, tooltip "Help for this screen")
    in the app bar of Log/home, Kitchen (section follows the selected tab), History,
    Insights, Settings, recipe import, cook mode and fridge scan.
- New ARB strings (en/de): `helpTitle`, `helpTooltip`, `helpOpenInBrowser`,
  `settingsHelp`.

#### A.5 — GitHub Pages

- New workflow `.github/workflows/help-pages.yml`: on push to `main` touching
  `platewise/help/**` (plus manual `workflow_dispatch`), runs
  `actions/upload-pages-artifact` on `platewise/help` and `actions/deploy-pages`.
- URL: `https://iwozere.github.io/e-food/` (`/en/`, `/de/`). The Dart constant
  `helpBaseUrl` holds it for "Open in browser".
- **One-time manual step (repo owner):** Settings → Pages → Source:
  "GitHub Actions". Pages needs a **public repository**, or a paid plan for a
  private one.

#### A.6 — Tests (in `flutter test`, so CI keeps help and app in sync)

- Every `HelpSection` id exists as `<section id>` in both `en` and `de` pages.
- Both pages have the same sections in the same order.
- Every `src` referenced by the pages exists under `help/`, and every `<img>` has
  `alt`, `width` and `height`.
- Total size of `help/media/` stays under the budget (B.4).
- Widget test: `HelpButton` pushes `/help?section=…` with the right id.
  WebView itself isn't rendered in widget tests; the route is tested with a fake
  controller.

**A ships with static PNG screenshots** (taken with `adb exec-out screencap`), so
the guide is usable before the capture pipeline exists.

**Effort:** medium (writing the content is most of it).

---

### CR-10-B — Scripted captures and animated WebP

#### B.1 — Scenes as integration tests

`platewise/integration_test/help_scenes/`, one file per clip (e.g.
`fridge_scan_test.dart`). Each scene:

- Starts the real app widget tree through a capture harness
  (`help_scenes/harness.dart`) with:
  - **Demo data:** a fresh database seeded from `integration_test/help_scenes/demo_seed.dart`
    (a fictional week of meals, recipes, fridge items). Never the user's data.
  - **Canned AI:** Riverpod overrides replace the Gemini client with fixed JSON
    answers, so no API key, no network, same result every run.
  - **Fixed inputs:** the camera/image picker are overridden to return bundled demo
    photos (`integration_test/help_scenes/photos/`); the barcode scanner is
    overridden to emit a fixed code.
  - **Locale** from `--dart-define=HELP_LOCALE=en|de`; theme light.
  - **Tap indicator:** a `Listener` overlay draws a fading circle at each pointer
    down. Flutter test taps are synthesised inside the engine, so Android's
    "show touches" wouldn't show them.
- Drives the scene with normal finders and taps, with short `pump` pauses so a
  viewer can follow (about 0.6 s per step).
- Prints `HELP_SCENE_START <name>` before the first step and `HELP_SCENE_END <name>`
  after the last, which tell the host script when to record.

Parts of the app that need small changes so they can be overridden (provider seams
for camera, image picker and scanner) are made in B, not hacks in test code. They
must not change behaviour.

#### B.2 — Host script `platewise/tool/help_capture/capture.py`

Python like the other tools, run on Windows/macOS/Linux:

```
python tool/help_capture/capture.py --device <adb id> [--locale en,de] [--scene fridge_scan,...]
```

For each scene and locale:

1. Prepares the device: system UI demo mode (fixed clock 09:41, full battery, no
   notifications), animations at 1×, portrait.
2. Runs `flutter test integration_test/help_scenes/<scene>_test.dart -d <device>
   --dart-define=HELP_LOCALE=<lc>` and watches its output.
3. On `HELP_SCENE_START` starts `adb shell screenrecord --bit-rate 6M`; on
   `HELP_SCENE_END` stops it (SIGINT) and pulls the mp4.
4. Converts with ffmpeg to `help/media/<lc>/<scene>.webp`:
   `fps=12, scale=360:-2:flags=lanczos, crop status/nav bars,
   libwebp_anim -quality 70 -compression_level 6 -loop 0`, plus the first frame as
   `<scene>.png` (poster for reduced motion).
5. Leaves demo mode and prints a size report.

`--still <scene>` writes only a PNG screenshot at a named step, for the static
images in A.

#### B.3 — Devices

- Recording uses an **Android emulator** (Pixel-class AVD, API 35+, 1080×2400) for
  consistent framing. This machine has no AVD yet; B adds a short setup note in
  `tool/help_capture/README.md` (`sdkmanager`/`avdmanager` commands).
- **iOS uses the same clips.** The UI is Material on both platforms and the screens
  match; recording on iOS would need a Mac and adds no information. The help text
  names platform differences where they exist (permissions dialogs, share sheet).

#### B.4 — Budget

- Clip length 5–12 s; target ≤ 400 KB per clip, hard limit 700 KB.
- `help/media/` total ≤ 10 MB for both languages (about 12 clips + stills each).
  The test in A.6 enforces it.

**Effort:** medium–large (seams for camera/scanner, the harness, ~12 scenes × 2 locales).

---

## Dependencies

- `webview_flutter` (A). Covers Android and iOS; no extra platform setup needed for
  asset loading.
- `integration_test` from the Flutter SDK (B, dev only).
- Host tools for B: Python 3, ffmpeg with `libwebp_anim` (present), Android SDK
  emulator + adb.

## Edge cases

- App locale other than en/de → English help.
- Dark mode in the app → `Help.open(…, 'dark')`, regardless of the WebView's own
  system setting.
- Section id unknown to an older help build → the page opens at the top (no error).
- A link to an external site inside help → opened in the browser, never inside the
  app's WebView.
- WebView unavailable (very old Android System WebView) → the screen shows an error
  with "Open in browser".
- UI changes break a scene → the scene test fails; captures are rerun with one
  command. A.6 stays green as long as section ids and files exist.

## Open points

- **iOS can't be built or checked on this Windows machine.** The viewer uses only
  standard `webview_flutter` APIs, but someone has to run it once on an iPhone or
  simulator (needs a Mac).
- Repository visibility: if `iwozere/e-food` is private, Pages needs a paid plan or
  a separate public repo for the help.

## Implementation order (suggested)

1. A.1–A.3: pages skeleton (en + de), CSS/JS, then content section by section.
2. A.4: viewer, route, entry points, strings.
3. A.6 tests; A.5 Pages workflow.
4. Static screenshots via `capture.py --still`, or by hand with `screencap` before B
   exists.
5. B.1 seams and harness, B.2 script, then scenes one by one; replace stills with
   clips.

## Implementation status

2026-12-27: **CR-10-A done** (commit ab599d8). **CR-10-B done** (not yet committed when written).

- Pages: `platewise/help/{en,de}/index.html`, `assets/help.css`, `assets/help.js`,
  website-only `index.html` with language redirect. 14 sections in both languages.
- Viewer: `lib/features/help/` (`HelpSection`, `HelpScreen`/`HelpWebView`,
  `HelpButton`), route `/help?section=`. Help buttons on Log (camera), Kitchen
  (section follows the tab), History, Insights, Settings, cook mode, recipe
  import and fridge photo scan; a Help tile at the top of Settings.
- Pages workflow: `.github/workflows/help-pages.yml`.
- Tests: `test/help_pages_test.dart` (sections in sync, links, files, image
  attributes, no network references, media budget, pubspec assets, entry points).

Deviations:

- **Stills are rendered, not captured with adb.** `tool/help_capture/stills_test.dart`
  (`flutter test tool/help_capture/stills_test.dart`) renders 6 screens per
  language from the real app with invented demo data, Roboto and Material icons,
  at 540 × 1170 px. No device, no personal data, reproducible. The camera view is
  a drawn plate (`demo_viewfinder.dart`), the recipe photo a drawn pan. Needs one
  small seam in the app: `cameraOverrideProvider` in `capture_screen.dart`.
  - Limitation: the test engine has no font fallback, so the 🔥 in Insights and
    the → in the Settings API key hint render as empty boxes. Recordings in B use
    a real device and don't have this.
- **Help is always light inside the app**, because the app has no dark theme.
  The website follows the system setting.
- Topic order: recipes and cook mode come before cooked dishes, matching the
  Kitchen tab's order.
- Media total: about 6 MB for both languages (stills, clips and posters).

CR-10-B (clips):

- **8 clips per language**, animated WebP at 360 px wide and 12 fps, each with a
  first-frame poster PNG for readers who prefer reduced motion: capture, barcode,
  import, cookmode, dish, fridge-scan, fridge-cook, history. All under 500 KB;
  six figures that were stills now play clips, two figures are new (import,
  fridge scan). Stills remain for screens without an interaction (results,
  recipe, fridge, insights, settings, units).
- **Scenes are integration tests**, `integration_test/help_scenes_test.dart`,
  with a harness (`integration_test/help_scenes/harness.dart`) that seeds the
  same demo data as the stills, returns canned AI answers (no network, no key),
  replaces camera, scanner and image picker with drawn stand-ins, and draws a
  circle at each tap (test taps are synthesised inside Flutter, so Android's
  "show touches" doesn't see them).
- **Host script** `tool/help_capture/capture.py` runs the scenes per language on
  an emulator, records between each scene's start and end markers with
  `adb screenrecord`, puts the status bar into demo mode, grants the
  notification permission so cook-mode timers don't open a dialog, and converts
  with ffmpeg. Setup notes: `tool/help_capture/README.md`.
- App seams added: `cameraOverrideProvider` (viewfinder and shutter) and
  `scannerOverrideProvider` (`barcode_scanner_screen.dart`, now a
  `ConsumerStatefulWidget`). Both default to null and are only overridden by the
  stills and scenes.
- **Android only.** The clips come from an Android emulator; the iOS app shows the
  same pages. Recording on iOS wasn't possible on Windows and the screens are the
  same Flutter UI.
- The emulator crashed with `-gpu swiftshader_indirect` on this machine;
  `-gpu host` works.
