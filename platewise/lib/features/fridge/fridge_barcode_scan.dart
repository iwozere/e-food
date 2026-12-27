import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/pantry_repository.dart';
import '../../core/database/products_repository.dart';
import '../../core/services/food_synonyms.dart';
import '../../core/services/open_food_facts_service.dart';
import '../../core/services/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cached_product.dart';
import '../../models/pantry_item.dart';
import '../barcode/barcode_scanner_screen.dart';

/// Barcodes straight into the fridge, one after another (CR-07-B.3).
class FridgeBarcodeScan extends ConsumerWidget {
  const FridgeBarcodeScan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return BarcodeScannerScreen(
      onContinuousScan: (code) => addScannedProduct(
        code,
        products: ref.read(productsRepositoryProvider),
        off: ref.read(offServiceProvider),
        pantry: ref.read(pantryRepositoryProvider),
        l: l,
      ),
    );
  }
}

/// Looks [code] up (local cache, then Open Food Facts), adds it to the fridge
/// and returns the toast text. A product that can't be found is added as
/// "Unknown product {code}", to be renamed in the list.
Future<String> addScannedProduct(
  String code, {
  required ProductsRepository products,
  required OpenFoodFactsService off,
  required PantryRepository pantry,
  required AppLocalizations l,
}) async {
  CachedProduct? product = await products.getByBarcode(code);
  if (product == null) {
    try {
      product = await off.lookup(code);
      await products.upsert(product);
    } catch (_) {
      // Not found or offline: still worth recording.
    }
  }
  final now = DateTime.now();
  final name = product?.name.trim().isNotEmpty == true
      ? product!.name.trim()
      : l.fridgeScanUnknown(code);
  await pantry.addOrMerge(PantryItem(
    name: name,
    matchKey: product == null ? 'barcode $code' : normaliseFoodName(name),
    quantityG: product?.packSizeG,
    source: PantrySource.barcode,
    // Only cached products may be referenced (cached_products holds them).
    barcode: product == null ? null : code,
    kcalPer100g: product == null || product.kcalPer100g <= 0
        ? null
        : product.kcalPer100g,
    proteinPer100g: product?.proteinG,
    carbsPer100g: product?.carbsG,
    fatPer100g: product?.fatG,
    addedAt: now,
    updatedAt: now,
  ));
  return product == null ? l.fridgeScanUnknownAdded : l.fridgeScanAdded(name);
}
