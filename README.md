# Platewise

![Flutter CI](https://github.com/iwozere/e-food/actions/workflows/flutter-ci.yml/badge.svg)

A mobile app (Android and iOS) that estimates the calories in a meal from a
photo. Put a **fork, knife or spoon** next to the plate as a ruler, take a
picture, and get an ingredient-by-ingredient breakdown you can correct before
saving. No account; your data stays on the phone.

**Help:** [iwozere.github.io/e-food](https://iwozere.github.io/e-food/) (English and
German). The same pages are built into the app and work offline.

---

## What it does

- **Photo estimate.** Gemini identifies the food and estimates weights, using
  the utensil to judge size. Calories per 100 g come from bundled food databases
  (USDA, Swiss Food Composition Database) where a match is plausible.
- **Barcode.** Products from Open Food Facts, single items or a meal built from
  several.
- **Kitchen.**
  - *Recipes*: write your own or import them from a link, photos or pasted text;
    scale servings; cook mode with step timers.
  - *Cooked dishes*: a batch you cooked and weighed; log portions by weight.
  - *Fridge*: what you have at home (typed, scanned by barcode or from a photo)
    and which recipes you can cook from it.
- **History and Insights.** Day totals against a daily goal, search, favourites,
  streaks, averages and macros.
- **Units.** Grams or ounces, kcal or kJ, cm or inches, and kitchen measures
  (pieces, spoons, cups). Data is always stored in grams and kcal.
- **Languages.** English and German.

## Privacy

Meals, photos, recipes and the fridge are stored only on the device. Data leaves
it only for:

- **Google Gemini**, with the user's own API key: photos analysed, recipes
  imported, fridge photos and recipe-idea requests;
- **Open Food Facts**: barcode numbers;
- **recipe websites**: the page being imported.

The API key is kept in the OS secure storage (Keychain / Keystore).

---

## Repository

```
e-food/
├── docs/                 Specification, architecture decisions, change requests (CR-01 … CR-10), reviews
├── .github/workflows/    CI (analyze + test) and the help-pages deploy
└── platewise/            The Flutter app — see platewise/README.md
```

## Getting started

Prerequisites: Flutter 3.50 (stable), Android SDK 35+ or Xcode 15+, and a free
Gemini API key from [Google AI Studio](https://aistudio.google.com) (sign in, then
**Get API key → Create API key**).

```bash
cd platewise
flutter pub get
flutter run
```

On first launch, open **Settings → AI Model** and paste the key; the app checks
it before saving. Developer details (tests, assets, help media, architecture)
are in [platewise/README.md](platewise/README.md).

## Documents

- [Project specification](docs/project-specification.md) — the original product spec (written under the working name ForkScale)
- [Architecture decisions](docs/architecture-decisions.md) — ADRs, including the rename to Platewise
- Change requests: [CR-06 recipes](docs/change-request-06.md), [CR-07 fridge](docs/change-request-07.md),
  [CR-08 units](docs/change-request-08.md), [CR-09 rename](docs/change-request-09.md),
  [CR-10 help](docs/change-request-10.md); each has an *Implementation status* section
- [Roadmap](docs/roadmap.md)
