import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'help_section.dart';

/// App bar button that opens the help pages at [section] (CR-10).
class HelpButton extends StatelessWidget {
  final HelpSection section;
  final Color? color;
  const HelpButton(this.section, {super.key, this.color});

  @override
  Widget build(BuildContext context) => IconButton(
    icon: Icon(Icons.help_outline, color: color),
    tooltip: AppLocalizations.of(context).helpTooltip,
    onPressed: () => context.push('/help?section=${section.name}'),
  );
}
