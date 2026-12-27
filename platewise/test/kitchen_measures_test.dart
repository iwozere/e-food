import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:platewise/core/units/kitchen_measures.dart';

void main() {
  final table = KitchenMeasuresTable.fromJson(
    jsonDecode(File('assets/data/kitchen_measures.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('KitchenMeasuresTable', () {
    test('pieces by English, German and Swiss names', () {
      expect(table.pieceWeight('eggs'), 50);
      expect(table.pieceWeight('Eier'), 50);
      expect(table.pieceWeight('2 large eggs'), 50);
      expect(table.pieceWeight('Rüebli'), 70);
      expect(table.pieceWeight('carrots'), 70);
      expect(table.pieceWeight('Zwiebeln'), 110);
    });

    test('the most specific key wins, never a more specific one', () {
      expect(table.pieceWeight('cherry tomatoes'), 15);
      expect(table.pieceWeight('tomatoes'), 120);
      expect(table.density('olive oil'), 0.92);
      expect(table.density('brown sugar'), 0.83);
      expect(table.density('sugar'), 0.85);
    });

    test('volumes use density; cups follow the locale', () {
      expect(
        table.gramsPerUnit(KitchenUnit.tbsp, 'Mehl', locale: 'de'),
        closeTo(7.95, 1e-9),
      );
      expect(
        table.gramsPerUnit(KitchenUnit.cup, 'milk', locale: 'en-US'),
        closeTo(247.2, 1e-9),
      );
      expect(
        table.gramsPerUnit(KitchenUnit.cup, 'milk', locale: 'de-CH'),
        closeTo(257.5, 1e-9),
      );
      expect(
        table.gramsPerUnit(KitchenUnit.cup, 'milk', locale: 'en'),
        closeTo(247.2, 1e-9),
      );
      expect(
        table.gramsPerUnit(KitchenUnit.cup, 'milk', locale: 'en-GB'),
        closeTo(257.5, 1e-9),
      );
      expect(table.gramsPerUnit(KitchenUnit.ml, 'Wasser', locale: 'de'), 1);
      expect(
        table.gramsPerUnit(KitchenUnit.pinch, 'anything', locale: 'en'),
        0.4,
      );
    });

    test('unknown foods are not guessed', () {
      expect(
        table.gramsPerUnit(KitchenUnit.tbsp, 'harissa', locale: 'en'),
        isNull,
      );
      expect(
        table.gramsPerUnit(KitchenUnit.pcs, 'flour', locale: 'en'),
        isNull,
      );
      expect(table.gramsPerUnit(KitchenUnit.pcs, '', locale: 'en'), isNull);
    });
  });

  group('KitchenMeasure', () {
    test('stored columns read back only when complete', () {
      expect(
        KitchenMeasure.fromStored('pcs', 2, 50),
        const KitchenMeasure(KitchenUnit.pcs, 2, 50),
      );
      expect(KitchenMeasure.fromStored('pcs', 2, 50)!.grams, 100);
      expect(KitchenMeasure.fromStored(null, 2, 50), isNull);
      expect(KitchenMeasure.fromStored('bushel', 2, 50), isNull);
      expect(KitchenMeasure.fromStored('pcs', null, 50), isNull);
      expect(KitchenMeasure.fromStored('pcs', 2, 0), isNull);
    });

    test('scaling rounds the way a cook measures', () {
      const eggs = KitchenMeasure(KitchenUnit.pcs, 3, 50);
      expect(eggs.scaled(0.5).amount, 1.5);
      expect(eggs.scaled(0.4).amount, 1); // 1.2 → 1
      expect(eggs.scaled(0.1).amount, 0.5); // never zero
      expect(
        const KitchenMeasure(KitchenUnit.tbsp, 1, 15).scaled(1.5).amount,
        1.5,
      );
      expect(
        const KitchenMeasure(KitchenUnit.tsp, 1, 5).scaled(0.3).amount,
        0.25,
      );
      expect(
        const KitchenMeasure(KitchenUnit.ml, 250, 1).scaled(1 / 3).amount,
        83,
      );
      expect(
        const KitchenMeasure(KitchenUnit.pinch, 1, 0.4).scaled(0.5).amount,
        1,
      );
    });
  });
}
