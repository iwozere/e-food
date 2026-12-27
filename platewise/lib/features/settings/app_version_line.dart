import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/app_version.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

/// "Platewise 1.1.0 (2) · BLS 4.0" at the end of Settings and Data sources,
/// so a screenshot shows the build (CR-11-F). Long-press copies it.
class AppVersionLine extends ConsumerWidget {
  const AppVersionLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.watch(appVersionProvider).value?.label;
    if (label == null) return const SizedBox.shrink();
    return GestureDetector(
      onLongPress: () async {
        final messenger = ScaffoldMessenger.of(context);
        final copied = AppLocalizations.of(context).settingsVersionCopied;
        await Clipboard.setData(ClipboardData(text: label));
        messenger.showSnackBar(SnackBar(content: Text(copied)));
      },
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: AppColors.subtle),
      ),
    );
  }
}
