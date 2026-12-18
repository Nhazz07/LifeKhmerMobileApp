import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/nutrition_repository.dart';
import '../domain/nutrition_models.dart';
import 'food_catalog_screen.dart';

class NutritionRootScreen extends ConsumerWidget {
  const NutritionRootScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authenticated = ref.watch(authControllerProvider).isAuthenticated;
    return authenticated
        ? const NutritionDiaryScreen()
        : const FoodCatalogScreen();
  }
}

class NutritionDiaryScreen extends ConsumerStatefulWidget {
  const NutritionDiaryScreen({super.key});

  @override
  ConsumerState<NutritionDiaryScreen> createState() =>
      _NutritionDiaryScreenState();
}

class _NutritionDiaryScreenState extends ConsumerState<NutritionDiaryScreen> {
  DateTime _selectedDay = dateOnly(DateTime.now());

  Future<void> _pickDate() async {
    final now = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _selectedDay = dateOnly(picked));
    }
  }

  void _shiftDay(int days) {
    final next = _selectedDay.add(Duration(days: days));
    if (next.isAfter(dateOnly(DateTime.now()))) return;
    setState(() => _selectedDay = dateOnly(next));
  }

  Future<void> _deleteMeal(Meal meal) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.nutritionDeleteMealTitle),
        content: Text(l10n.nutritionDeleteMealConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(nutritionRepositoryProvider).deleteMeal(meal.id);
      ref.invalidate(dailyMealsProvider);
      ref.invalidate(dailyNutritionSummaryProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) showAppSnackBar(context, l10n.commonSuccess);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, l10n.messageFor(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final meals = ref.watch(dailyMealsProvider(_selectedDay));
    final summary = ref.watch(dailyNutritionSummaryProvider(_selectedDay));
    final isToday = isSameDay(_selectedDay, DateTime.now());

    return Scaffold(
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dailyMealsProvider);
            ref.invalidate(dailyNutritionSummaryProvider);
            await Future.wait([
              ref.read(dailyMealsProvider(_selectedDay).future),
              ref.read(dailyNutritionSummaryProvider(_selectedDay).future),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              AppPageHeader(
                title: l10n.nutritionDiary,
                subtitle: l10n.nutritionDiarySubtitle,
                trailing: IconButton.filledTonal(
                  tooltip: l10n.nutritionCatalog,
                  onPressed: () => context.go('/nutrition/catalog'),
                  icon: const Icon(Icons.menu_book_rounded),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: l10n.commonBack,
                            onPressed: () => _shiftDay(-1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: TextButton.icon(
                              onPressed: _pickDate,
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(formatDate(_selectedDay)),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.commonNext,
                            onPressed: isToday ? null : () => _shiftDay(1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    summary.when(
                      loading: () => const AppCard(
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, _) => AppCard(
                        child: Row(
                          children: [
                            Expanded(child: Text(l10n.messageFor(error))),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(dailyNutritionSummaryProvider),
                              child: Text(l10n.commonRetry),
                            ),
                          ],
                        ),
                      ),
                      data: (data) => _DiarySummaryCard(summary: data),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.nutritionMeals,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => context.go('/nutrition/catalog'),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(l10n.nutritionCatalog),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    meals.when(
                      loading: () => LoadingView(message: l10n.commonLoading),
                      error: (error, _) => ErrorView(
                        error: error,
                        onRetry: () => ref.invalidate(dailyMealsProvider),
                      ),
                      data: (items) {
                        if (items.isEmpty) {
                          return EmptyState(
                            icon: Icons.restaurant_outlined,
                            title: l10n.nutritionNoMealsToday,
                            message: l10n.nutritionDiarySubtitle,
                          );
                        }
                        return Column(
                          children: items
                              .map(
                                (meal) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _MealCard(
                                    meal: meal,
                                    onDelete: () => _deleteMeal(meal),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DiarySummaryCard extends StatelessWidget {
  const _DiarySummaryCard({required this.summary});

  final NutritionSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.nutritionDailySummary,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: 34,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.nutritionCalories,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${summary.calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 26),
          Row(
            children: [
              Expanded(
                child: _MacroValue(
                  label: l10n.dashProtein,
                  value: summary.protein,
                  unit: l10n.commonGrams,
                ),
              ),
              Expanded(
                child: _MacroValue(
                  label: l10n.dashCarbs,
                  value: summary.carbohydrates,
                  unit: l10n.commonGrams,
                ),
              ),
              Expanded(
                child: _MacroValue(
                  label: l10n.dashFat,
                  value: summary.fat,
                  unit: l10n.commonGrams,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroValue extends StatelessWidget {
  const _MacroValue({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final double value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${value.toStringAsFixed(1)} $unit',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal, required this.onDelete});

  final Meal meal;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.restaurant_rounded,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.foodName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${l10n.mealTypeName(meal.mealType)} • ${formatTime(meal.consumedAt)} • ${meal.portionGrams.toStringAsFixed(0)} ${l10n.commonGrams}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${meal.calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                tooltip: l10n.commonDelete,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                '${l10n.dashProtein}: ${meal.protein.toStringAsFixed(1)} ${l10n.commonGrams}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                '${l10n.dashCarbs}: ${meal.carbohydrates.toStringAsFixed(1)} ${l10n.commonGrams}',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                '${l10n.dashFat}: ${meal.fat.toStringAsFixed(1)} ${l10n.commonGrams}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          if (meal.notes != null && meal.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              meal.notes!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
