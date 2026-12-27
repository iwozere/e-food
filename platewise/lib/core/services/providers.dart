import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/pantry_repository.dart';
import '../database/meals_repository.dart';
import '../database/products_repository.dart';
import '../database/cookbook_repository.dart';
import '../database/cooked_dishes_repository.dart';
import 'gemini_service.dart';
import 'image_service.dart';
import 'nutrition_reference_service.dart';
import 'open_food_facts_service.dart';
import 'pantry_ai_service.dart';
import 'recipe_import_service.dart';
import 'bls_service.dart';
import 'sfcd_service.dart';
import 'usda_service.dart';

/// The Gemini API key is a sensitive credential, so it is kept in the OS secure
/// store (Keychain / EncryptedSharedPreferences) rather than plaintext prefs.
const geminiKeyStorageKey = 'gemini_api_key';
// flutter_secure_storage v10 deprecated EncryptedSharedPreferences (the Jetpack
// Security library Google retired); the plugin now uses its own ciphers and
// migrates existing values automatically on first access, so no options needed.
const geminiKeyStorage = FlutterSecureStorage();

final geminiApiKeyProvider = FutureProvider<String?>((ref) async {
  // Preferred location: secure storage.
  final secure = await geminiKeyStorage.read(key: geminiKeyStorageKey);
  if (secure != null && secure.isNotEmpty) return secure;

  // One-time migration: an earlier build stored the key in plaintext
  // SharedPreferences. If we still find it there, move it into secure storage
  // and erase the plaintext copy. Runs on first read after upgrade, so it
  // happens even if the user never opens Settings.
  final prefs = await SharedPreferences.getInstance();
  final legacy = prefs.getString(geminiKeyStorageKey);
  if (legacy != null && legacy.isNotEmpty) {
    await geminiKeyStorage.write(key: geminiKeyStorageKey, value: legacy);
    await prefs.remove(geminiKeyStorageKey);
    return legacy;
  }
  return null;
});

final geminiServiceProvider = Provider<GeminiService?>((ref) {
  final keyAsync = ref.watch(geminiApiKeyProvider);
  return keyAsync.value != null
      ? GeminiService(
          apiKey: keyAsync.value!,
          reference: ref.watch(nutritionReferenceServiceProvider),
        )
      : null;
});

final imageServiceProvider = Provider<ImageService>((_) => ImageService());

/// Recipe import works without a Gemini key only for pages with structured
/// recipe data; the service reports [RecipeImportFailure.noApiKey] otherwise.
final recipeImportServiceProvider = Provider<RecipeImportService>((ref) {
  return RecipeImportService(
    apiKey: ref.watch(geminiApiKeyProvider).value,
    reference: ref.watch(nutritionReferenceServiceProvider),
    images: ref.watch(imageServiceProvider),
  );
});

final pantryAiServiceProvider = Provider<PantryAiService>(
    (ref) => PantryAiService(ref.watch(recipeImportServiceProvider)));

final usdaServiceProvider = Provider<UsdaService>((_) => UsdaService());

/// USDA and BLS together, for replacing AI calorie guesses (CR-11-B).
final nutritionReferenceServiceProvider = Provider<NutritionReferenceService>(
  (ref) => NutritionReferenceService(
    usda: ref.watch(usdaServiceProvider),
    bls: ref.watch(blsServiceProvider),
  ),
);

final mealsRepositoryProvider =
    Provider<MealsRepository>((_) => MealsRepository());

/// Emits a new value after every MealsRepository write. Watching this provider
/// in any FutureProvider causes it to automatically refetch after writes —
/// eliminating the need for manual ref.invalidate calls.
final mealsChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(mealsRepositoryProvider).changes,
);

final productsRepositoryProvider =
    Provider<ProductsRepository>((_) => ProductsRepository());

final dishesRepositoryProvider =
    Provider<CookedDishesRepository>((_) => CookedDishesRepository());

/// Emits after every CookedDishesRepository write. Watch it in a FutureProvider to
/// refetch automatically — the dish analogue of [mealsChangesProvider].
final dishesChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(dishesRepositoryProvider).changes,
);

final cookbookRepositoryProvider =
    Provider<CookbookRepository>((_) => CookbookRepository());

/// Emits after every CookbookRepository write (see [mealsChangesProvider]).
final cookbookChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(cookbookRepositoryProvider).changes,
);

final pantryRepositoryProvider =
    Provider<PantryRepository>((_) => PantryRepository());

/// Emits after every PantryRepository write (see [mealsChangesProvider]).
final pantryChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(pantryRepositoryProvider).changes,
);

final offServiceProvider =
    Provider<OpenFoodFactsService>((_) => OpenFoodFactsService());

final sfcdServiceProvider = Provider<SfcdService>((_) => SfcdService());

final blsServiceProvider = Provider<BlsService>((_) => BlsService());

final dailyGoalProvider = FutureProvider<int>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt('daily_goal') ?? 2000;
});

final utensilLengthsProvider =
    FutureProvider<Map<String, double>>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return {
    'fork': prefs.getDouble('fork_length_cm') ?? 18.5,
    'knife': prefs.getDouble('knife_length_cm') ?? 21.0,
    'spoon': prefs.getDouble('spoon_length_cm') ?? 20.0,
  };
});

