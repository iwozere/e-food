import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../cookbook/cookbook_view.dart';
import '../dishes/dishes_view.dart';

enum KitchenTab { recipes, dishes }

/// Kitchen tab: recipes (templates) and cooked dishes (batches), CR-06-A.
class KitchenScreen extends StatefulWidget {
  final KitchenTab initialTab;
  const KitchenScreen({super.key, this.initialTab = KitchenTab.recipes});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  late KitchenTab _tab = widget.initialTab;

  @override
  void didUpdateWidget(KitchenScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A link with ?tab=… while the tab is already open switches the segment.
    if (oldWidget.initialTab != widget.initialTab) _tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.kitchenTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<KitchenTab>(
                segments: [
                  ButtonSegment(
                    value: KitchenTab.recipes,
                    label: Text(l.kitchenSegmentRecipes,
                        overflow: TextOverflow.ellipsis),
                  ),
                  ButtonSegment(
                    value: KitchenTab.dishes,
                    label: Text(l.dishesTitle, overflow: TextOverflow.ellipsis),
                  ),
                ],
                selected: {_tab},
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  foregroundColor: Colors.white,
                  selectedBackgroundColor: Colors.white,
                  selectedForegroundColor: AppColors.primary,
                ),
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _tab == KitchenTab.recipes
            ? CookbookView.showCreateMenu(context)
            : DishesView.createNew(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: IndexedStack(
        index: _tab.index,
        children: const [CookbookView(), DishesView()],
      ),
    );
  }
}
