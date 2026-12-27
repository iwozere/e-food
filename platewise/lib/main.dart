import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/units/unit_prefs_provider.dart';
import 'core/units/unit_scope.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load locale data so DateFormat works for non-default locales (e.g. de).
  await initializeDateFormatting();
  final units = await loadUnitPrefs();
  runApp(
    ProviderScope(
      overrides: [initialUnitPrefsProvider.overrideWithValue(units)],
      child: const PlatewiseApp(),
    ),
  );
}

class PlatewiseApp extends ConsumerWidget {
  const PlatewiseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final units = ref.watch(unitPrefsProvider);
    return MaterialApp.router(
      builder: (context, child) => UnitScope(prefs: units, child: child!),
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: appTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
