import 'package:flutter_test/flutter_test.dart';
import 'package:fork_scale/core/services/open_food_facts_service.dart';

void main() {
  double kcal(Map<String, dynamic> n) =>
      OpenFoodFactsService.kcalFromNutriments(n);

  test('prefers the kcal field', () {
    expect(kcal({'energy-kcal_100g': 250, 'energy_100g': 1046}), 250);
  });

  test('converts the kilojoule fallback', () {
    expect(kcal({'energy_100g': 2000}), closeTo(478, 0.1));
    expect(kcal({'energy-kj_100g': '2000'}), closeTo(478, 0.1));
  });

  test('ignores kJ typed into the kcal field', () {
    expect(kcal({'energy-kcal_100g': 2000, 'energy_100g': 2000}),
        closeTo(478, 0.1));
  });

  test('keeps real zeros and treats missing or absurd values as unknown', () {
    expect(kcal({'energy-kcal_100g': 0, 'energy_100g': 2000}), 0);
    expect(kcal({}), 0);
    expect(kcal({'energy_100g': 99999}), 0);
  });
}
