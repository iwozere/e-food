/// Name normalisation for matching fridge items against recipe ingredients
/// (CR-07-A.3). Pure Dart.
///
/// `normaliseFoodName("500 g frische Rüebli")` and `normaliseFoodName("carrots")`
/// both give `carrot`: lowercase, diacritics folded, amounts and filler words
/// dropped, words singularised, then mapped through [_synonyms] (en + de, with
/// Swiss variants) to one English key. A key only has to be consistent, not
/// pretty: "anana" for "Ananas" is fine as long as both sides produce it.
library;

String normaliseFoodName(String name) {
  final basic = _basicKey(name);
  if (basic.isEmpty) return '';
  final whole = _synonymIndex[basic];
  if (whole != null) return whole;
  // Map word by word, so "rote Zwiebel" becomes "rote onion" and still
  // matches "onion" by its last word (see [foodKeysMatch]).
  final words = basic.split(' ');
  return [for (final w in words) _synonymIndex[w] ?? w].join(' ');
}

/// Whether two keys name the same food: equal, or one is the other with
/// extra words in front ("cherry tomato" ⊇ "tomato", "olive oil" ⊇ "oil").
/// The head noun comes last in English keys, so "tomato paste" does not match
/// "tomato".
bool foodKeysMatch(String a, String b) {
  if (a.isEmpty || b.isEmpty) return false;
  return a == b || a.endsWith(' $b') || b.endsWith(' $a');
}

/// Key without synonyms; also used to build the synonym index.
String _basicKey(String name) {
  final folded = _fold(name.toLowerCase())
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      // "500g" → "500 g", so amount and unit are dropped as separate tokens.
      .replaceAllMapped(RegExp(r'(\d)([a-z])'), (m) => '${m[1]} ${m[2]}');
  return folded
      .split(RegExp(r'\s+'))
      .where((w) =>
          w.isNotEmpty &&
          !RegExp(r'^\d+$').hasMatch(w) &&
          !_units.contains(w) &&
          !_fillers.contains(w))
      .map(_singular)
      .join(' ');
}

String _fold(String s) {
  const map = {
    'ä': 'a', 'à': 'a', 'á': 'a', 'â': 'a', 'å': 'a',
    'ö': 'o', 'ò': 'o', 'ó': 'o', 'ô': 'o',
    'ü': 'u', 'ù': 'u', 'ú': 'u', 'û': 'u',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ç': 'c', 'ñ': 'n', 'ß': 'ss', 'œ': 'oe', 'æ': 'ae',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(map[ch] ?? ch);
  }
  return b.toString();
}

/// Plural → singular, English and German, kept deliberately simple.
String _singular(String w) {
  if (w.length <= 3) return w;
  // German
  if (w.endsWith('eln') || w.endsWith('ern')) return w.substring(0, w.length - 1);
  if (w.endsWith('en') && w.length > 4) return w.substring(0, w.length - 1);
  // English
  if (w.endsWith('ies') && w.length > 4) return '${w.substring(0, w.length - 3)}y';
  if (w.endsWith('oes')) return w.substring(0, w.length - 2);
  if (RegExp(r'(ch|sh|ss|x)es$').hasMatch(w)) return w.substring(0, w.length - 2);
  if (w.endsWith('s') && !RegExp(r'(ss|us|is|os|hs)$').hasMatch(w)) {
    return w.substring(0, w.length - 1);
  }
  return w;
}

const _units = {
  'g', 'gr', 'gram', 'grams', 'gramm', 'kg', 'mg', 'ml', 'l', 'dl', 'cl',
  'oz', 'lb', 'lbs', 'tbsp', 'tsp', 'el', 'tl', 'cup', 'cups', 'pc', 'pcs',
  'x', 'prise', 'pinch', 'bund', 'bunch', 'zehe', 'zehen', 'clove', 'cloves',
  'handful', 'handvoll', 'stuck', 'stk', 'piece', 'pieces', 'can', 'cans',
  'dose', 'dosen', 'packung', 'pack', 'package', 'beutel', 'bag', 'glas', 'jar',
  'becher', 'tub', 'scheibe', 'scheiben', 'slice', 'slices',
};

const _fillers = {
  // English
  'fresh', 'organic', 'raw', 'large', 'small', 'medium', 'big', 'ripe',
  'chopped', 'sliced', 'diced', 'whole', 'frozen', 'canned', 'tinned',
  'of', 'a', 'an', 'the', 'some', 'about', 'approx', 'optional',
  // German
  'frisch', 'frische', 'frischer', 'frisches', 'bio', 'gross', 'grosse',
  'grosser', 'klein', 'kleine', 'kleiner', 'mittelgross', 'reif', 'reife',
  'gehackt', 'gehackte', 'gewurfelt', 'gewurfelte', 'geschnitten', 'ganz',
  'ganze', 'tiefgekuhlt', 'tk', 'ca', 'etwa', 'von', 'der', 'die', 'das',
  'ein', 'eine', 'einige', 'etwas', 'nach', 'belieben',
};

/// English key → variants (any language). Variants are written naturally and
/// normalised by the same rules when the index is built.
const _synonyms = <String, List<String>>{
  'egg': ['ei', 'eier'],
  'milk': ['milch', 'vollmilch'],
  'cream': ['rahm', 'sahne', 'schlagsahne', 'vollrahm', 'halbrahm', 'kochsahne',
    'kochrahm', 'heavy cream', 'double cream', 'whipping cream'],
  'sour cream': ['saure sahne', 'sauerrahm', 'schmand'],
  'creme fraiche': ['crème fraîche'],
  'cheese': ['käse'],
  'parmesan': ['parmigiano', 'parmigiano reggiano', 'parmesan cheese', 'parmesankäse'],
  'mozzarella': ['mozzarella cheese'],
  'feta': ['feta cheese', 'fetakäse', 'schafskäse'],
  'cream cheese': ['frischkäse'],
  'yogurt': ['joghurt', 'jogurt', 'yoghurt', 'naturjoghurt'],
  'quark': ['magerquark', 'speisequark'],
  'onion': ['zwiebel'],
  'spring onion': ['frühlingszwiebel', 'lauchzwiebel', 'scallion', 'green onion'],
  'garlic': ['knoblauch', 'knoblauchzehe'],
  'carrot': ['karotte', 'möhre', 'rüebli'],
  'potato': ['kartoffel', 'erdapfel'],
  'tomato': ['tomate', 'paradeiser'],
  'cherry tomato': ['kirschtomate', 'cherrytomate', 'cocktailtomate'],
  'capsicum': ['paprikaschote', 'peperoni', 'bell pepper', 'red pepper',
    'green pepper', 'yellow pepper', 'sweet pepper'],
  'chili': ['chilli', 'chili pepper', 'chilischote'],
  'cucumber': ['gurke', 'salatgurke'],
  'zucchini': ['courgette', 'zucchetti', 'zucchino'],
  'eggplant': ['aubergine'],
  'mushroom': ['pilz', 'pilze', 'champignon'],
  'spinach': ['spinat', 'blattspinat'],
  'lettuce': ['kopfsalat', 'blattsalat'],
  'cabbage': ['kohl', 'weisskohl', 'weisskraut'],
  'broccoli': ['brokkoli'],
  'cauliflower': ['blumenkohl'],
  'leek': ['lauch', 'porree'],
  'celery': ['sellerie', 'stangensellerie', 'staudensellerie'],
  'pea': ['erbse'],
  'bean': ['bohne'],
  'green bean': ['grüne bohne'],
  'lentil': ['linse'],
  'chickpea': ['kichererbse', 'garbanzo'],
  'corn': ['mais', 'sweetcorn', 'zuckermais'],
  'rice': ['reis'],
  'pasta': ['nudel', 'teigware', 'teigwaren'],
  'flour': ['mehl', 'weizenmehl', 'wheat flour', 'all purpose flour', 'plain flour'],
  'sugar': ['zucker'],
  'salt': ['salz', 'meersalz', 'sea salt'],
  'pepper': ['pfeffer', 'black pepper', 'schwarzer pfeffer'],
  'oil': ['öl', 'speiseöl', 'vegetable oil', 'cooking oil'],
  'olive oil': ['olivenöl'],
  'sunflower oil': ['sonnenblumenöl'],
  'rapeseed oil': ['rapsöl', 'canola oil'],
  'vinegar': ['essig'],
  'balsamic vinegar': ['balsamico', 'balsamessig'],
  'water': ['wasser'],
  'minced meat': ['hackfleisch', 'hack', 'gehacktes', 'faschiertes', 'ground beef',
    'minced beef', 'beef mince', 'mince', 'ground meat', 'rinderhack',
    'rindshackfleisch'],
  'chicken breast': ['hähnchenbrust', 'hühnerbrust', 'pouletbrust',
    'chicken fillet', 'hähnchenbrustfilet', 'pouletbrüstli'],
  'chicken': ['hähnchen', 'huhn', 'poulet'],
  'beef': ['rind', 'rindfleisch'],
  'pork': ['schwein', 'schweinefleisch'],
  'bacon': ['speck', 'frühstücksspeck'],
  'ham': ['schinken', 'kochschinken'],
  'salmon': ['lachs', 'lachsfilet'],
  'tuna': ['thunfisch'],
  'shrimp': ['garnele', 'crevette', 'prawn'],
  'lemon': ['zitrone'],
  'lime': ['limette'],
  'apple': ['apfel'],
  'banana': ['banane'],
  'orange': ['apfelsine'],
  'bread': ['brot'],
  'honey': ['honig'],
  'mustard': ['senf'],
  'tomato paste': ['tomatenmark', 'tomato puree'],
  'passata': ['passierte tomate'],
  'stock': ['brühe', 'bouillon', 'broth', 'fond'],
  'parsley': ['petersilie'],
  'basil': ['basilikum'],
  'coriander': ['koriander', 'cilantro'],
  'chive': ['schnittlauch'],
  'ginger': ['ingwer'],
  'oat': ['haferflocke', 'hafer', 'rolled oat', 'oatmeal'],
  'almond': ['mandel'],
  'walnut': ['walnuss'],
  'coconut milk': ['kokosmilch'],
  'soy sauce': ['sojasauce', 'sojasosse', 'soja sauce'],
  'baking powder': ['backpulver'],
  'yeast': ['hefe'],
  'cinnamon': ['zimt'],
  'paprika powder': ['paprikapulver', 'edelsüss paprika'],
};

final Map<String, String> _synonymIndex = () {
  final index = <String, String>{};
  for (final MapEntry(key: canonical, value: variants) in _synonyms.entries) {
    final target = _basicKey(canonical);
    index[target] = target;
    for (final v in variants) {
      index[_basicKey(v)] = target;
    }
  }
  return index;
}();
