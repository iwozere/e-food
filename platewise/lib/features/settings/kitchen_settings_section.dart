import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/kitchen_prefs.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../fridge/fridge_cook_screen.dart' show dietLabel;

/// Settings → Kitchen (CR-07): staples, diet for recipe ideas, and the
/// fridge update after cooking.
class KitchenSettingsSection extends ConsumerWidget {
  const KitchenSettingsSection({super.key});

  Future<void> _addStaple(
      BuildContext context, WidgetRef ref, List<String> staples) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddStapleDialog(),
    );
    final v = name?.trim() ?? '';
    if (v.isEmpty || staples.any((s) => s.toLowerCase() == v.toLowerCase())) {
      return;
    }
    await ref.read(kitchenPrefsProvider.notifier).setStaples([...staples, v]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final prefs = ref.watch(kitchenPrefsProvider).value;
    if (prefs == null) return const SizedBox.shrink();
    final notifier = ref.read(kitchenPrefsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            l.settingsSectionKitchen.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppColors.subtle,
              letterSpacing: 1,
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.settingsStaples,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(l.settingsStaplesHint,
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.subtle)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final s in prefs.staples)
                    InputChip(
                      label: Text(s),
                      onDeleted: () => notifier.setStaples(
                          [...prefs.staples]..remove(s)),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text(l.settingsAddStaple),
                    onPressed: () => _addStaple(context, ref, prefs.staples),
                  ),
                ]),
                const Divider(height: 24),
                Text(l.settingsDiet,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final f in DietFlag.all)
                    FilterChip(
                      selected: prefs.diet.contains(f),
                      label: Text(dietLabel(l, f)),
                      onSelected: (_) => notifier.toggleDiet(f),
                    ),
                ]),
                const Divider(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.settingsAutoDeduct),
                  value: prefs.autoDeduct,
                  onChanged: notifier.setAutoDeduct,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Owns its text controller, so it is disposed only after the dialog's exit
/// animation has finished with it.
class _AddStapleDialog extends StatefulWidget {
  const _AddStapleDialog();

  @override
  State<_AddStapleDialog> createState() => _AddStapleDialogState();
}

class _AddStapleDialogState extends State<_AddStapleDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.settingsAddStaple),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.actionCancel)),
        FilledButton(
            onPressed: () => Navigator.pop(context, _ctrl.text),
            child: Text(l.actionAdd)),
      ],
    );
  }
}
