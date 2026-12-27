import 'dart:io';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/services/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/unit_scope.dart';
import '../../l10n/app_localizations.dart';
import '../../models/enums.dart';
import '../../models/meal.dart';
import '../../widgets/meal_type_label.dart';
import 'history_providers.dart';
import '../help/help_button.dart';
import '../help/help_section.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchCtrl = TextEditingController();
  String? _query;
  DateTime? _selectedDay;
  bool _showStarredOnly = false;
  String? _mealType; // DB column name value, passed directly to getMeals()

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    setState(() {
      _query = v.isEmpty ? null : v;
      _selectedDay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filter = (
      query: _query,
      day: _selectedDay,
      starredOnly: _showStarredOnly,
      mealType: _mealType,
    );
    final mealsAsync = ref.watch(historyMealsProvider(filter));
    final dayTotalAsync = ref.watch(historyDayTotalProvider);
    final weeklyAsync = ref.watch(historyWeeklyKcalProvider);
    final goal = (ref.watch(dailyGoalProvider).value ?? 2000).toDouble();
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.historyTitle),
        actions: const [HelpButton(HelpSection.history)],
      ),
      floatingActionButton: null,
      body: Column(
        children: [
          _DaySummaryBar(dayTotalAsync: dayTotalAsync),
          weeklyAsync.when(
            loading: () => const SizedBox(height: 140),
            error: (_, _) => const SizedBox.shrink(),
            data: (weekly) => _WeeklyChart(
              kcals: weekly,
              goal: goal,
              selectedDay: _selectedDay,
              onDaySelected: (day) => setState(() {
                _selectedDay = day;
                _query = null;
                _searchCtrl.clear();
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: Text(l.historyStarred),
                    avatar: Icon(
                      _showStarredOnly ? Icons.star : Icons.star_border,
                      size: 16,
                      color: _showStarredOnly ? AppColors.accent : null,
                    ),
                    selected: _showStarredOnly,
                    onSelected: (v) => setState(() => _showStarredOnly = v),
                    selectedColor: AppColors.accent.withValues(alpha: 0.15),
                    checkmarkColor: AppColors.accent,
                    showCheckmark: false,
                  ),
                  for (final type in [
                    'breakfast',
                    'lunch',
                    'dinner',
                    'snack',
                  ]) ...[
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(mealTypeLabelFromDb(l, type)),
                      selected: _mealType == type,
                      onSelected: (v) =>
                          setState(() => _mealType = v ? type : null),
                      selectedColor: AppColors.primary.withValues(alpha: 0.15),
                      checkmarkColor: AppColors.primary,
                      showCheckmark: false,
                    ),
                  ],
                  if (_selectedDay != null) ...[
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(
                        DateFormat.MMMEd(locale).format(_selectedDay!),
                        style: const TextStyle(fontSize: 12),
                      ),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      onDeleted: () => setState(() => _selectedDay = null),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: l.historySearchHint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: mealsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(l.commonError('$e'))),
              data: (meals) => meals.isEmpty
                  ? const _EmptyState()
                  : _MealList(
                      meals: meals,
                      onRefresh: () {
                        ref.invalidate(historyMealsProvider);
                        ref.invalidate(historyDayTotalProvider);
                        ref.invalidate(historyWeeklyKcalProvider);
                      }, // pull-to-refresh: explicitly reload even with no DB write
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Weekly bar chart ──────────────────────────────────────────────────────────

class _WeeklyChart extends StatelessWidget {
  final List<double> kcals; // index 0 = 6 days ago, index 6 = today
  final double goal;
  final DateTime? selectedDay;
  final ValueChanged<DateTime?> onDaySelected;

  const _WeeklyChart({
    required this.kcals,
    required this.goal,
    required this.selectedDay,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateTime.now();
    final days = List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return DateTime(d.year, d.month, d.day);
    });

    final maxKcal = kcals.fold(0.0, (m, v) => v > m ? v : m);
    final chartMax = (maxKcal > goal ? maxKcal : goal) * 1.15;

    return SizedBox(
      height: 140,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        child: BarChart(
          BarChartData(
            maxY: chartMax > 0 ? chartMax : 2500,
            barGroups: List.generate(7, (i) {
              final isToday = i == 6;
              final d = days[i];
              final sel = selectedDay;
              final isSelected =
                  sel != null &&
                  sel.year == d.year &&
                  sel.month == d.month &&
                  sel.day == d.day;
              final color = isSelected
                  ? AppColors.accent
                  : (isToday && sel == null)
                  ? AppColors.accent.withValues(alpha: 0.75)
                  : AppColors.primary.withValues(alpha: 0.5);
              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: kcals[i],
                    color: color,
                    width: 20,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ],
              );
            }),
            extraLinesData: goal > 0
                ? ExtraLinesData(
                    horizontalLines: [
                      HorizontalLine(
                        y: goal,
                        color: AppColors.error.withValues(alpha: 0.35),
                        strokeWidth: 1,
                        dashArray: [5, 4],
                        label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topRight,
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.subtle,
                          ),
                          labelResolver: (_) => l.historyGoalLine,
                        ),
                      ),
                    ],
                  )
                : ExtraLinesData(),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i > 6) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        i == 6
                            ? l.historyToday
                            : DateFormat('E', locale).format(days[i]),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.subtle,
                        ),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(show: false),
            barTouchData: BarTouchData(
              handleBuiltInTouches: false,
              touchCallback: (event, response) {
                if (event is FlTapUpEvent && response?.spot != null) {
                  final i = response!.spot!.touchedBarGroup.x;
                  final tapped = days[i];
                  final sel = selectedDay;
                  final alreadySelected =
                      sel != null &&
                      sel.year == tapped.year &&
                      sel.month == tapped.month &&
                      sel.day == tapped.day;
                  onDaySelected(alreadySelected ? null : tapped);
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ── Day summary bar ───────────────────────────────────────────────────────────

class _DaySummaryBar extends ConsumerWidget {
  final AsyncValue<double> dayTotalAsync;
  const _DaySummaryBar({required this.dayTotalAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = (ref.watch(dailyGoalProvider).value ?? 2000).toDouble();
    final total = dayTotalAsync.value ?? 0.0;
    final fraction = (total / goal).clamp(0.0, 1.0);
    final overGoal = total > goal;
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${DateFormat.EEEE(locale).format(DateTime.now())}, '
                  '${DateFormat.MMMd(locale).format(DateTime.now())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l.historyDayTotal(
                    context.units.energyValue(total), context.units.energy(goal)),
                style: TextStyle(
                  color: overGoal ? AppColors.error : AppColors.accent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: Colors.white24,
              color: overGoal ? AppColors.error : AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Meal list ─────────────────────────────────────────────────────────────────

class _MealList extends StatelessWidget {
  final List<Meal> meals;
  final VoidCallback onRefresh;
  const _MealList({required this.meals, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    // Assign a monotonically increasing group index each time the date changes.
    // Meals are ordered newest-first, so group 0 = most recent date.
    final groupOf = <int, int>{};
    int group = -1;
    String? lastKey;
    for (final meal in meals) {
      final dt = meal.createdAt;
      final key = '${dt.year}-${dt.month}-${dt.day}';
      if (key != lastKey) {
        group++;
        lastKey = key;
      }
      groupOf[meal.id!] = group;
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: meals.length,
      itemBuilder: (context, i) => _MealTile(
        meal: meals[i],
        onRefresh: onRefresh,
        dateGroupIndex: groupOf[meals[i].id!]!,
      ),
    );
  }
}

class _MealTile extends ConsumerWidget {
  final Meal meal;
  final VoidCallback onRefresh;
  final int dateGroupIndex;
  const _MealTile({
    required this.meal,
    required this.onRefresh,
    required this.dateGroupIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Dismissible(
      key: ValueKey(meal.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l.historyDeleteTitle),
            content: Text(l.historyDeleteBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l.actionCancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(
                  l.actionDelete,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        );
        return confirmed ?? false;
      },
      onDismissed: (_) async {
        await ref.read(mealsRepositoryProvider).deleteMeal(meal.id!);
        onRefresh();
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.historyMealDeleted)));
        }
      },
      child: GestureDetector(
        onLongPress: () => _showContextMenu(context, ref),
        child: ListTile(
          tileColor: dateGroupIndex.isEven
              ? AppColors.background
              : AppColors.surface,
          onTap: () async {
            await context.push('/history/${meal.id}');
            if (context.mounted) onRefresh();
          },
          leading: _Thumbnail(path: meal.photoPath, source: meal.source),
          title: Text(
            meal.pending ? l.historyPending : (meal.name ?? _autoName(l, meal)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: meal.pending
                ? const TextStyle(
                    color: AppColors.subtle,
                    fontStyle: FontStyle.italic,
                  )
                : null,
          ),
          // The source badge sits here rather than under the kcal: three
          // lines in the trailing column don't fit a two-line tile.
          subtitle: Text(
            _subtitle(l, locale, meal),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: meal.pending
              ? const Icon(Icons.schedule, color: AppColors.subtle, size: 20)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: Icon(
                        meal.starred ? Icons.star : Icons.star_border,
                        size: 16,
                        color: meal.starred
                            ? AppColors.accent
                            : AppColors.subtle,
                      ),
                      onPressed: () async {
                        await ref
                            .read(mealsRepositoryProvider)
                            .starMeal(meal.id!, starred: !meal.starred);
                      },
                      tooltip: meal.starred ? l.historyUnstar : l.historyStar,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    Text(
                      context.units.energy(meal.totalKcal),
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _showContextMenu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy_outlined),
              title: Text(l.historyCopyToToday),
              onTap: () => Navigator.pop(context, 'copy'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: Text(
                l.actionDelete,
                style: const TextStyle(color: AppColors.error),
              ),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'copy') {
      final newId = await ref
          .read(mealsRepositoryProvider)
          .copyMealToToday(meal);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.historyCopiedToToday(meal.name ?? l.historyMealFallback),
            ),
            action: SnackBarAction(
              label: l.actionView,
              onPressed: () => context.push('/history/$newId'),
            ),
          ),
        );
      }
    } else if (action == 'delete') {
      await ref.read(mealsRepositoryProvider).deleteMeal(meal.id!);
      onRefresh();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.historyMealDeleted)));
      }
    }
  }

  String _autoName(AppLocalizations l, Meal meal) {
    if (meal.items.isEmpty) return l.historyMealFallback;
    final names = meal.items.take(2).map((i) => i.name).join(', ');
    return meal.items.length > 2 ? '$names…' : names;
  }

  String _subtitle(AppLocalizations l, String locale, Meal meal) {
    // Locale skeletons: "Dec 27, 1:11 PM" in English, "27. Dez., 13:11" in German.
    final time = '${DateFormat.MMMd(locale).format(meal.createdAt)}, '
        '${DateFormat.jm(locale).format(meal.createdAt)}';
    if (meal.pending) return time;
    final parts = [
      ?_sourceBadge(l, meal.source),
      mealTypeLabel(l, meal.mealType),
      time,
    ].where((p) => p.isNotEmpty);
    return parts.join(' · ');
  }
}

// ── Shared helpers ────────────────────────────────────────────────────────────

class _Thumbnail extends StatelessWidget {
  final String path;
  final MealSource source;
  const _Thumbnail({required this.path, this.source = MealSource.camera});

  @override
  Widget build(BuildContext context) {
    final file = File(path);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.file(
        file,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        cacheWidth: 112,
        cacheHeight: 112,
        errorBuilder: (_, _, _) => Container(
          width: 56,
          height: 56,
          color: AppColors.primary.withValues(alpha: 0.1),
          child: Center(
            child: Text(switch (source) {
              MealSource.barcode => '🔖',
              MealSource.recipePortion => '🍳',
              MealSource.recipeServing => '📖',
              MealSource.camera => '',
            }, style: const TextStyle(fontSize: 24)),
          ),
        ),
      ),
    );
  }
}

/// Where a meal came from, for the row subtitle; null for camera meals.
String? _sourceBadge(AppLocalizations l, MealSource source) => switch (source) {
  MealSource.barcode => '🔖 ${l.sourceBarcode}',
  MealSource.recipePortion => '🍳 ${l.sourceDish}',
  MealSource.recipeServing => '📖 ${l.sourceRecipe}',
  MealSource.camera => null,
};

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.restaurant_menu, size: 64, color: AppColors.subtle),
          const SizedBox(height: 16),
          Text(
            l.historyEmptyTitle,
            style: const TextStyle(color: AppColors.subtle, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            l.historyEmptySubtitle,
            style: const TextStyle(color: AppColors.subtle, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
