import 'dart:ui' show Locale;

/// Topics of the help pages in `help/<lang>/index.html` (CR-10). Each name is
/// the id of a `<section>` in both pages; test/help_pages_test.dart keeps the
/// enum and the pages in sync.
enum HelpSection {
  start,
  capture,
  barcode,
  kitchen,
  cookbook,
  cookmode,
  dishes,
  fridge,
  history,
  insights,
  settings,
  units,
  privacy,
  faq,
}

/// Where help/ is published by .github/workflows/help-pages.yml.
const helpBaseUrl = 'https://iwozere.github.io/e-food/';

/// Help exists in en and de; every other app locale gets English.
String helpLanguage(Locale locale) => locale.languageCode == 'de' ? 'de' : 'en';

String helpAssetPath(String lang) => 'help/$lang/index.html';

Uri helpWebUrl(String lang, [HelpSection? section]) => Uri.parse(
  '$helpBaseUrl$lang/index.html${section == null ? '' : '#${section.name}'}',
);
