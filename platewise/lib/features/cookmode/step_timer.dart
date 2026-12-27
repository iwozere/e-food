/// Reads a cooking time from a step's text ("Simmer for 20 minutes",
/// "25–30 Min. backen", "1 hour 15 minutes"), for steps without a stored
/// timer. A range gives its lower end, so the cook checks early rather than
/// late. Returns seconds, or null when the text names no time.
int? detectTimerSeconds(String text) {
  final matches = _duration.allMatches(text).toList();
  if (matches.isEmpty) return null;
  final first = matches.first;
  var seconds = _seconds(first);
  // "1 hour 15 minutes" / "1 Std. 15 Min.": add a smaller unit right after.
  if (matches.length > 1) {
    final next = matches[1];
    final between = text.substring(first.end, next.start);
    if (_unitRank(next) < _unitRank(first) &&
        RegExp(r'^\s*(and|und|,)?\s*$', caseSensitive: false).hasMatch(between)) {
      seconds += _seconds(next);
    }
  }
  return seconds > 0 ? seconds : null;
}

/// Formats seconds as m:ss, or h:mm:ss from one hour.
String formatTimer(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '$m:${two(sec)}';
}

final _duration = RegExp(
  r'(\d+(?:[.,]\d+)?|½)'
  r'(?:\s*(?:-|–|—|to|bis)\s*\d+(?:[.,]\d+)?)?'
  r'\s*'
  r'(hours?|hrs?|h|stunden?|std\.?|minutes?|mins?|minuten?|min\.?|m|'
  r'seconds?|secs?|sekunden?|sek\.?|s)'
  r'(?![a-zäöüß])',
  caseSensitive: false,
);

int _unitRank(RegExpMatch m) {
  final u = m.group(2)!.toLowerCase();
  if (u.startsWith('h') || u.startsWith('st')) return 3;
  if (u.startsWith('m')) return 2;
  return 1;
}

int _seconds(RegExpMatch m) {
  final raw = m.group(1)!;
  final value =
      raw == '½' ? 0.5 : double.parse(raw.replaceAll(',', '.'));
  return switch (_unitRank(m)) {
    3 => (value * 3600).round(),
    2 => (value * 60).round(),
    _ => value.round(),
  };
}
