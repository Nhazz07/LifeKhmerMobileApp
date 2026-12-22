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
import '../../dashboard/data/dashboard_repository.dart';
import '../data/nutrition_repository.dart';
import '../domain/nutrition_models.dart';

class AddMealScreen extends ConsumerStatefulWidget {
  const AddMealScreen({super.key, required this.foodId});

  final String foodId;

  @override
  ConsumerState<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends ConsumerState<AddMealScreen> {
  final _formKey = GlobalKey<FormState>();
  final _portionController = TextEditingController(text: '100');
  final _notesController = TextEditingController();
  late MealType _mealType;
  DateTime _consumedAt = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _mealType = _defaultMealType(DateTime.now());
  }

  @override
  void dispose() {
    _portionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  MealType _defaultMealType(DateTime time) {
    if (time.hour < 11) return MealType.breakfast;
    if (time.hour < 15) return MealType.lunch;
    if (time.hour < 21) return MealType.dinner;
    return MealType.snack;
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _consumedAt.isAfter(now) ? now : _consumedAt,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_consumedAt),
    );
    if (time == null || !mounted) return;
    var selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (selected.isAfter(now)) selected = now;
    setState(() => _consumedAt = selected);
  }

  Future<void> _submit(Food food) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final portion = double.parse(
      _portionController.text.trim().replaceAll(',', '.'),
    );
    try {
      await ref
          .read(nutritionRepositoryProvider)
          .createMeal(
            foodId: food.id,
            mealType: _mealType,
            portionGrams: portion,
            consumedAt: _consumedAt,
            notes: _notesController.text,
          );
      ref.invalidate(dailyMealsProvider);
      ref.invalidate(dailyNutritionSummaryProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (!mounted) return;
      showAppSnackBar(context, context.l10n.nutritionMealLogged);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/nutrition/diary');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = context.l10n.messageFor(error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foodAsync = ref.watch(foodDetailProvider(widget.foodId));
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/nutrition/diary'),
        title: Text(l10n.nutritionAddToDiary),
      ),
      body: SafeArea(
        child: foodAsync.when(
          loading: () => LoadingView(message: l10n.commonLoading),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(foodDetailProvider(widget.foodId)),
          ),
          data: (food) {
            final displayName = localizedFoodName(
              context,
              name: food.name,
              nameKm: food.nameKm,
            );
            final portion =
                double.tryParse(
                  _portionController.text.trim().replaceAll(',', '.'),
                ) ??
                0;
            final factor = portion / 100;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          FoodImage(
                            foodName: food.name,
                            width: 56,
                            height: 56,
                            borderRadius: 14,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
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
                              '${(food.caloriesPer100g * factor).toStringAsFixed(0)} ${l10n.commonKcal}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<MealType>(
                      initialValue: _mealType,
                      decoration: InputDecoration(
                        labelText: l10n.nutritionMealType,
                        prefixIcon: const Icon(Icons.restaurant_menu_rounded),
                      ),
                      items: MealType.values
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(l10n.mealTypeName(type)),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _mealType = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _portionController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.nutritionPortionGrams,
                        prefixIcon: const Icon(Icons.scale_outlined),
                      ),
                      validator: (value) {
                        final grams = double.tryParse(
                          (value ?? '').trim().replaceAll(',', '.'),
                        );
                        if (grams == null || grams <= 0 || grams > 5000) {
                          return l10n.nutritionPortionInvalid;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const AppIconBadge(
                            icon: Icons.schedule_rounded,
                            color: AppColors.blue,
                            size: 40,
                            iconSize: 20,
                            radius: 12,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.nutritionLoggedAt,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatDateTime(_consumedAt),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _saving ? null : _pickDateTime,
                            child: Text(l10n.apptChangeDateTime),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      maxLength: 1000,
                      decoration: InputDecoration(
                        labelText: l10n.nutritionNoteOptional,
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.nutritionPerServing,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${portion.toStringAsFixed(0)} ${l10n.commonGrams}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _PreviewStat(
                                  label: l10n.nutritionCalories,
                                  value:
                                      '${(food.caloriesPer100g * factor).toStringAsFixed(0)} ${l10n.commonKcal}',
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _PreviewStat(
                                  label: l10n.dashProtein,
                                  value:
                                      '${(food.proteinPer100g * factor).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _PreviewStat(
                                  label: l10n.dashCarbs,
                                  value:
                                      '${(food.carbohydratesPer100g * factor).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: AppColors.amber,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _PreviewStat(
                                  label: l10n.dashFat,
                                  value:
                                      '${(food.fatPer100g * factor).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: AppColors.coral,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      AppNotice(
                        icon: Icons.error_outline_rounded,
                        message: _error!,
                        color: scheme.error,
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _saving ? null : () => _submit(food),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(l10n.nutritionSaveMeal),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PreviewStat extends StatelessWidget {
  const _PreviewStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Expanded(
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
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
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
