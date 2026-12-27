import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/cook_mode_platform.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/cookbook_recipe.dart';
import '../shared/ingredient_amount.dart';
import 'step_timer.dart';
import '../help/help_button.dart';
import '../help/help_section.dart';

/// Wall clock for cook-mode timers; tests replace it.
final cookModeClockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// A countdown started from a step. [endsAt] is wall-clock time, so the
/// display stays right after the app was in the background.
class _StepTimer {
  final int alertId;
  final int step; // 0-based
  final DateTime endsAt;
  _StepTimer(this.alertId, this.step, this.endsAt);

  int remainingSeconds(DateTime now) =>
      (endsAt.difference(now).inMilliseconds / 1000).ceil();
}

/// Full-screen, step-by-step cooking (CR-06-E): large step text, timers that
/// also alert in the background, an ingredient checklist with grams for the
/// chosen servings, and the screen kept on.
class CookModeScreen extends ConsumerStatefulWidget {
  /// The recipe already scaled to the servings being cooked.
  final CookbookRecipe recipe;

  /// Opened from the dish editor ("Cook this"): the last step goes back to it
  /// instead of opening a new one.
  final bool fromDishEditor;

  const CookModeScreen({
    super.key,
    required this.recipe,
    this.fromDishEditor = false,
  });

  @override
  ConsumerState<CookModeScreen> createState() => _CookModeScreenState();
}

class _CookModeScreenState extends ConsumerState<CookModeScreen> {
  static var _nextAlertId = 7000;

  final _pages = PageController();
  final _timers = <_StepTimer>[];
  final _checked = <int>{};
  late final CookModePlatform _platform;
  late final DateTime Function() _now;
  Timer? _ticker;
  int _page = 0;

  CookbookRecipe get _recipe => widget.recipe;
  int get _stepCount => _recipe.steps.length;

  @override
  void initState() {
    super.initState();
    _platform = ref.read(cookModePlatformProvider);
    _now = ref.read(cookModeClockProvider);
    _platform.keepScreenOn(true);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final t in _timers) {
      _platform.cancelAlert(t.alertId);
    }
    _platform.keepScreenOn(false);
    _pages.dispose();
    super.dispose();
  }

  int? _timerFor(int step) {
    final s = _recipe.steps[step];
    return s.timerSeconds ?? detectTimerSeconds(s.text);
  }

  void _startTimer(int step, int seconds) {
    final l = AppLocalizations.of(context);
    final timer = _StepTimer(_nextAlertId++, step,
        _now().add(Duration(seconds: seconds)));
    setState(() => _timers.add(timer));
    _platform.scheduleAlert(
      timer.alertId,
      Duration(seconds: seconds),
      title: l.cookTimerNotificationTitle(_recipe.name),
      body: l.cookTimerNotificationBody(step + 1),
      channel: l.cookTimerChannel,
    );
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  /// Fired every second while timers exist: redraws them, and alerts once
  /// for each one that has just run out.
  final _alerted = <int>{};
  void _tick() {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final now = _now();
    for (final t in _timers) {
      if (t.remainingSeconds(now) <= 0 && _alerted.add(t.alertId)) {
        // In the foreground: alert on time instead of waiting for the
        // (inexact) scheduled notification.
        _platform.cancelAlert(t.alertId);
        _platform.alertNow(
          t.alertId,
          title: l.cookTimerNotificationTitle(_recipe.name),
          body: l.cookTimerNotificationBody(t.step + 1),
          channel: l.cookTimerChannel,
        );
        HapticFeedback.heavyImpact();
      }
    }
    setState(() {});
  }

  void _stopTimer(_StepTimer t) {
    _platform.cancelAlert(t.alertId);
    setState(() {
      _timers.remove(t);
      _alerted.remove(t.alertId);
      if (_timers.isEmpty) {
        _ticker?.cancel();
        _ticker = null;
      }
    });
  }

  bool get _hasRunningTimers {
    final now = _now();
    return _timers.any((t) => t.remainingSeconds(now) > 0);
  }

  Future<bool> _confirmLeave() async {
    if (!_hasRunningTimers) return true;
    final l = AppLocalizations.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.cookLeaveTitle),
        content: Text(l.cookLeaveBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.actionCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.cookLeave)),
        ],
      ),
    );
    return leave ?? false;
  }

  /// Back to where cook mode was opened from; opened directly (a deep link),
  /// to the recipe.
  void _leave() => context.canPop()
      ? context.pop()
      : context.go('/cookbook/${_recipe.id}');

  Future<void> _finish() async {
    if (!await _confirmLeave() || !mounted) return;
    if (widget.fromDishEditor) {
      _leave();
    } else {
      context.pushReplacement('/dishes/new', extra: {'fromRecipe': _recipe});
    }
  }

  void _go(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  void _showIngredients() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.95,
          builder: (ctx, scroll) => _IngredientChecklist(
            recipe: _recipe,
            checked: _checked,
            controller: scroll,
            onToggle: (i) => setSheet(() => setState(() {
              if (!_checked.remove(i)) _checked.add(i);
            })),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = _now();
    final last = _stepCount == 0 || _page == _stepCount - 1;
    return PopScope(
      canPop: !_hasRunningTimers,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // pop() is not blocked by canPop; dispose cancels the timers' alerts.
        if (await _confirmLeave() && context.mounted) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.maybePop(context),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_recipe.name, overflow: TextOverflow.ellipsis),
              if (_stepCount > 0)
                Text(l.cookStepOf(_page + 1, _stepCount),
                    style: const TextStyle(fontSize: 13)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: l.mealDetailIngredients,
              icon: const Icon(Icons.checklist),
              onPressed: _showIngredients,
            ),
            const HelpButton(HelpSection.cookmode),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_timers.isNotEmpty)
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    children: [
                      for (final t in _timers)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _TimerChip(
                            timer: t,
                            now: now,
                            onTap: () => _go(t.step),
                            onStop: () => _stopTimer(t),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: _stepCount == 0
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(l.cookNoSteps,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 20)),
                        ),
                      )
                    : PageView.builder(
                        controller: _pages,
                        itemCount: _stepCount,
                        onPageChanged: (p) => setState(() => _page = p),
                        itemBuilder: (_, i) {
                          final seconds = _timerFor(i);
                          final running = _timers.any((t) =>
                              t.step == i && t.remainingSeconds(now) > 0);
                          return _StepPage(
                            number: i + 1,
                            text: _recipe.steps[i].text,
                            timerSeconds: seconds,
                            onStartTimer: seconds == null || running
                                ? null
                                : () => _startTimer(i, seconds),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(children: [
                  if (_stepCount > 1)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _page > 0 ? () => _go(_page - 1) : null,
                        icon: const Icon(Icons.chevron_left),
                        label: Text(l.cookBack),
                      ),
                    ),
                  if (_stepCount > 1) const SizedBox(width: 12),
                  Expanded(
                    flex: last ? 2 : 1,
                    child: last
                        ? FilledButton.icon(
                            onPressed: _finish,
                            icon: const Icon(Icons.scale_outlined),
                            label: Text(l.cookDoneWeigh,
                                textAlign: TextAlign.center),
                          )
                        : FilledButton.icon(
                            onPressed: () => _go(_page + 1),
                            icon: const Icon(Icons.chevron_right),
                            label: Text(l.cookNext),
                          ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  final int number;
  final String text;
  final int? timerSeconds;
  final VoidCallback? onStartTimer;
  const _StepPage({
    required this.number,
    required this.text,
    required this.timerSeconds,
    required this.onStartTimer,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            child: Text('$number',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 20),
          Text(text, style: const TextStyle(fontSize: 26, height: 1.35)),
          if (timerSeconds != null) ...[
            const SizedBox(height: 28),
            FilledButton.tonalIcon(
              onPressed: onStartTimer,
              icon: const Icon(Icons.timer_outlined),
              label: Text(l.cookStartTimer(formatTimer(timerSeconds!))),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimerChip extends StatelessWidget {
  final _StepTimer timer;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onStop;
  const _TimerChip({
    required this.timer,
    required this.now,
    required this.onTap,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final left = timer.remainingSeconds(now);
    final done = left <= 0;
    return InputChip(
      avatar: Icon(done ? Icons.alarm_on : Icons.timer_outlined,
          size: 18, color: done ? Colors.white : AppColors.primary),
      label: Text(done
          ? l.cookTimerDone(timer.step + 1)
          : l.cookTimerLabel(timer.step + 1, formatTimer(left))),
      labelStyle: TextStyle(
          color: done ? Colors.white : null,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()]),
      backgroundColor: done ? AppColors.accent : null,
      onPressed: onTap,
      onDeleted: onStop,
      deleteIcon: Icon(Icons.close, size: 18, color: done ? Colors.white : null),
      deleteButtonTooltipMessage: l.cookTimerStop,
    );
  }
}

class _IngredientChecklist extends StatelessWidget {
  final CookbookRecipe recipe;
  final Set<int> checked;
  final ScrollController controller;
  final ValueChanged<int> onToggle;
  const _IngredientChecklist({
    required this.recipe,
    required this.checked,
    required this.controller,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = recipe.ingredients;
    return ListView.builder(
      controller: controller,
      itemCount: items.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              '${l.mealDetailIngredients} · ${l.cookbookServings(recipe.servings)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          );
        }
        final n = i - 1;
        final ing = items[n];
        final done = checked.contains(n);
        return CheckboxListTile(
          value: done,
          onChanged: (_) => onToggle(n),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(ing.name,
              style: TextStyle(
                  fontSize: 18,
                  decoration: done ? TextDecoration.lineThrough : null,
                  color: done ? AppColors.subtle : null)),
          subtitle: ing.originalText != null && ing.originalText != ing.name
              ? Text(ing.originalText!)
              : null,
          secondary: IngredientAmount(ing,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        );
      },
    );
  }
}
