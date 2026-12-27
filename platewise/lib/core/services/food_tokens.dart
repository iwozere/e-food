/// Word tokens of a food name, shared by the USDA and BLS matchers so both
/// sides of a comparison are normalised the same way.
library;

const _stopWords = {'and', 'with', 'the'};

/// Lowercased, singular word tokens of length > 2 (drops punctuation and
/// short words such as "of"/"in"/"&").
List<String> foodTokens(String s) {
  return s
      .toLowerCase()
      .replaceAll(RegExp('[éèê]'), 'e')
      .replaceAll('ñ', 'n')
      .split(RegExp(r'[^a-z0-9]+'))
      .where((t) => t.length > 2 && !_stopWords.contains(t))
      .map(_singular)
      .toList();
}

/// Rough singular form. It only has to treat both sides the same way, not be
/// correct English.
String _singular(String t) {
  if (t.length < 4 || !t.endsWith('s')) return t;
  if (RegExp(r'(ss|us|is)$').hasMatch(t)) return t;
  if (t.length > 4 && t.endsWith('ies')) {
    return '${t.substring(0, t.length - 3)}y';
  }
  if (RegExp(r'(oes|shes|ches|xes|sses)$').hasMatch(t)) {
    return t.substring(0, t.length - 2);
  }
  return t.substring(0, t.length - 1);
}
