import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/food_localization.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/food_image.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../../profile/data/profile_repository.dart';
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

  Future<void> _editSugarLimit(NutritionSummary summary) async {
    final l10n = context.l10n;
    final controller = TextEditingController(
      text: summary.dailySugarLimitG.toStringAsFixed(0),
    );
    final value = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(l10n.nutritionEditSugarLimit),
            content: TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.nutritionSugarLimitLabel,
                errorText: error,
                prefixIcon: const Icon(Icons.cake_outlined),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () {
                  final parsed = double.tryParse(
                    controller.text.trim().replaceAll(',', '.'),
                  );
                  if (parsed == null || parsed <= 0 || parsed > 2000) {
                    setState(() => error = l10n.nutritionSugarLimitInvalid);
                    return;
                  }
                  Navigator.of(dialogContext).pop(parsed);
                },
                child: Text(l10n.commonSave),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (value == null || !mounted) return;
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    try {
      final updated = await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            current: user,
            fullName: user.fullName,
            preferredLanguage: user.preferredLanguage,
            dateOfBirth: user.dateOfBirth,
            gender: user.gender,
            heightCm: user.heightCm,
            weightKg: user.weightKg,
            dailySugarLimitG: value,
          );
      await ref.read(authControllerProvider.notifier).applyUpdatedUser(updated);
      ref.invalidate(dailyNutritionSummaryProvider);
      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(profileProvider);
      if (mounted) showAppSnackBar(context, l10n.nutritionSugarLimitSaved);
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
    final scheme = theme.colorScheme;
    final meals = ref.watch(dailyMealsProvider(_selectedDay));
    final summary = ref.watch(dailyNutritionSummaryProvider(_selectedDay));
    final isToday = isSameDay(_selectedDay, DateTime.now());

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/nutrition/add'),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.nutritionAddFood),
      ),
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
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              AppPageHeader(
                title: l10n.nutritionDiary,
                subtitle: l10n.nutritionDiarySubtitle,
                trailing: IconButton.filledTonal(
                  tooltip: l10n.nutritionCatalog,
                  onPressed: () => context.go('/nutrition/catalog'),
                  style: IconButton.styleFrom(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    minimumSize: const Size(46, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 21),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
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
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                              ),
                              label: Text(
                                formatDate(_selectedDay),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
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
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          ),
                        ),
                      ),
                      error: (error, _) => AppCard(
                        padding: const EdgeInsets.all(12),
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
                      data: (data) => _DiarySummaryCard(
                        summary: data,
                        onEditSugarLimit: () => _editSugarLimit(data),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SectionHeader(
                      title: l10n.nutritionMeals,
                      actionLabel: l10n.nutritionCatalog,
                      onAction: () => context.go('/nutrition/catalog'),
                    ),
                    const SizedBox(height: 10),
                    meals.when(
                      loading: () => LoadingView(message: l10n.commonLoading),
                      error: (error, _) => ErrorView(
                        error: error,
                        onRetry: () => ref.invalidate(dailyMealsProvider),
                      ),
                      data: (items) {
                        if (items.isEmpty) {
                          return AppCard(
                            padding: EdgeInsets.zero,
                            child: EmptyState(
                              icon: Icons.restaurant_outlined,
                              title: l10n.nutritionNoMealsToday,
                              message: l10n.nutritionDiarySubtitle,
                            ),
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
  const _DiarySummaryCard({
    required this.summary,
    required this.onEditSugarLimit,
  });

  final NutritionSummary summary;
  final VoidCallback onEditSugarLimit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.nutritionDailySummary,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const AppIconBadge(
                icon: Icons.local_fire_department_rounded,
                color: AppColors.amber,
                size: 54,
                iconSize: 27,
                radius: 17,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.nutritionCalories,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${summary.calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              Expanded(
                child: _MacroValue(
                  label: l10n.dashProtein,
                  value: summary.protein,
                  unit: l10n.commonGrams,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MacroValue(
                  label: l10n.dashCarbs,
                  value: summary.carbohydrates,
                  unit: l10n.commonGrams,
                  color: AppColors.amber,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MacroValue(
                  label: l10n.dashFat,
                  value: summary.fat,
                  unit: l10n.commonGrams,
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              const AppIconBadge(
                icon: Icons.cake_outlined,
                color: AppColors.violet,
                size: 38,
                iconSize: 19,
                radius: 12,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.nutritionDailySugar,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${summary.sugar.toStringAsFixed(1)} / ${summary.dailySugarLimitG.toStringAsFixed(0)} ${l10n.commonGrams}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: summary.isSugarOverLimit
                            ? scheme.error
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.nutritionEditSugarLimit,
                onPressed: onEditSugarLimit,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: summary.dailySugarLimitG <= 0
                  ? 0
                  : (summary.sugar / summary.dailySugarLimitG).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.violet.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation(
                summary.isSugarOverLimit ? scheme.error : AppColors.violet,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  summary.isSugarOverLimit
                      ? '${l10n.nutritionSugarOver}: ${summary.sugarRemaining.abs().toStringAsFixed(1)} ${l10n.commonGrams}'
                      : '${l10n.nutritionSugarRemaining}: ${summary.sugarRemaining.toStringAsFixed(1)} ${l10n.commonGrams}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: summary.isSugarOverLimit
                        ? scheme.error
                        : scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                l10n.nutritionSugarLimit,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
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
    required this.color,
  });

  final String label;
  final double value;
  final String unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${value.toStringAsFixed(1)} $unit',
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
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
    final scheme = theme.colorScheme;
    final displayName = localizedFoodName(context, name: meal.foodName);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FoodImage(
                foodName: meal.foodName,
                width: 54,
                height: 54,
                borderRadius: 14,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.mealTypeName(meal.mealType)} • ${formatTime(meal.consumedAt)} • ${meal.portionGrams.toStringAsFixed(0)} ${l10n.commonGrams}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      '${meal.calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: IconButton(
                      tooltip: l10n.commonDelete,
                      onPressed: onDelete,
                      padding: EdgeInsets.zero,
                      iconSize: 19,
                      style: IconButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _MacroTag(
                label:
                    '${l10n.dashProtein} ${meal.protein.toStringAsFixed(1)} ${l10n.commonGrams}',
              ),
              _MacroTag(
                label:
                    '${l10n.dashCarbs} ${meal.carbohydrates.toStringAsFixed(1)} ${l10n.commonGrams}',
              ),
              _MacroTag(
                label:
                    '${l10n.dashFat} ${meal.fat.toStringAsFixed(1)} ${l10n.commonGrams}',
              ),
              _MacroTag(
                label:
                    '${l10n.nutritionSugar} ${meal.sugar.toStringAsFixed(1)} ${l10n.commonGrams}',
              ),
            ],
          ),
          if (meal.notes != null && meal.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              meal.notes!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroTag extends StatelessWidget {
  const _MacroTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
