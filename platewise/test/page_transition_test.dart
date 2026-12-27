import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platewise/core/router/app_router.dart';
import 'package:platewise/features/dishes/dish_editor_screen.dart';
import 'package:platewise/main.dart';
import 'package:material_ui/material_ui.dart';

// go_router picks page transitions by looking for a MaterialApp ancestor. If it
// and the app use different Material libraries it finds none and silently
// falls back to pages without any transition.
void main() {
  testWidgets('pushed screens use Material page transitions', (t) async {
    await t.pumpWidget(const ProviderScope(child: PlatewiseApp()));
    await t.pump();
    final container =
        ProviderScope.containerOf(t.element(find.byType(PlatewiseApp)));
    container.read(routerProvider).push('/dishes/new');
    await t.pump();
    await t.pump(const Duration(seconds: 1));

    final screen = find.byType(DishEditorScreen);
    expect(screen, findsOneWidget);
    expect(ModalRoute.of(t.element(screen))!.settings, isA<MaterialPage<void>>());
  });
}
