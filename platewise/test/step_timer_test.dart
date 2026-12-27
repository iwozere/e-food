import 'package:flutter_test/flutter_test.dart';
import 'package:platewise/features/cookmode/step_timer.dart';

void main() {
  group('detectTimerSeconds', () {
    final cases = <String, int?>{
      'Simmer for 20 minutes.': 1200,
      'Bake at 180 °C for 25–30 min until golden.': 1500,
      'Cook 1 hour 15 minutes, stirring now and then.': 4500,
      'Leave to rest for 1.5 hours.': 5400,
      'Rest 30 seconds, then flip.': 30,
      '25-30 Min. backen.': 1500,
      'Etwa 1 Std. 10 Min. schmoren lassen.': 4200,
      '10 Minuten köcheln lassen': 600,
      'Bring to the boil, 2 h on low.': 7200,
      'Add 3 eggs and 200 g flour.': null,
      'Chop 2 medium onions.': null,
      'Season to taste.': null,
      'Add 4 slices of bread.': null,
    };
    cases.forEach((text, expected) {
      test(text, () => expect(detectTimerSeconds(text), expected));
    });
  });

  test('formatTimer', () {
    expect(formatTimer(0), '0:00');
    expect(formatTimer(65), '1:05');
    expect(formatTimer(1200), '20:00');
    expect(formatTimer(4500), '1:15:00');
    expect(formatTimer(-3), '0:00');
  });
}
