import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'kitchen_measures.dart';

/// The bundled kitchen-measure table (CR-08-C), loaded once: the provider
/// keeps it, so the asset bundle's own cache is skipped.
final kitchenMeasuresProvider = FutureProvider<KitchenMeasuresTable>((
  ref,
) async {
  final json = await rootBundle.loadString(
    'assets/data/kitchen_measures.json',
    cache: false,
  );
  return KitchenMeasuresTable.fromJson(
    jsonDecode(json) as Map<String, dynamic>,
  );
});
