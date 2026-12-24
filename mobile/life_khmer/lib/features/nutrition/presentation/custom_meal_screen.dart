import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/nutrition_repository.dart';
import '../domain/nutrition_models.dart';

class CustomMealScreen extends ConsumerStatefulWidget {
  const CustomMealScreen({super.key});

  @override
  ConsumerState<CustomMealScreen> createState() => _CustomMealScreenState();
}

class _CustomMealScreenState extends ConsumerState<CustomMealScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sugarController = TextEditingController();
  final _portionController = TextEditingController(text: '100');
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  final _fiberController = TextEditingController();
  final _notesController = TextEditingController();

  MealType _mealType = MealType.lunch;
  DateTime _consumedAt = DateTime.now();
  bool _showMore = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _mealType = _defaultMealType(DateTime.now());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sugarController.dispose();
    _portionController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    _fiberController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  MealType _defaultMealType(DateTime time) {
    if (time.hour < 11) return MealType.breakfast;
    if (time.hour < 15) return MealType.lunch;
    if (time.hour < 21) return MealType.dinner;
    return MealType.snack;
  }

  double _parse(String text, double fallback) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    return value ?? fallback;
  }

  double? _parseOptional(String text) {
    final raw = text.trim();
    if (raw.isEmpty) return null;
    return double.tryParse(raw.replaceAll(',', '.'));
  }

  String? _validateNonNegative(String? value, String message) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return null;
    final number = double.tryParse(raw.replaceAll(',', '.'));
    if (number == null || number < 0 || number > 100000) return message;
    return null;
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

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    final portion = _parse(_portionController.text, 100);
    if (portion <= 0 || portion > 5000) {
      setState(() => _error = l10n.nutritionPortionInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(nutritionRepositoryProvider)
          .createCustomMeal(
            foodName: _nameController.text,
            mealType: _mealType,
            sugar: _parse(_sugarController.text, 0),
            consumedAt: _consumedAt,
            portionGrams: portion,
            calories: _parseOptional(_caloriesController.text) ?? 0,
            protein: _parseOptional(_proteinController.text) ?? 0,
            carbohydrates: _parseOptional(_carbsController.text) ?? 0,
            fat: _parseOptional(_fatController.text) ?? 0,
            fiber: _parseOptional(_fiberController.text) ?? 0,
            notes: _notesController.text,
          );
      ref.invalidate(dailyMealsProvider);
      ref.invalidate(dailyNutritionSummaryProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (!mounted) return;
      showAppSnackBar(context, l10n.nutritionCustomMealSaved);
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
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/nutrition/diary'),
        title: Text(l10n.nutritionLogFoodTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppNotice(
                  icon: Icons.favorite_outline_rounded,
                  message: l10n.nutritionAddFoodSubtitle,
                  color: scheme.primary,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  enabled: !_saving,
                  maxLength: 150,
                  decoration: InputDecoration(
                    labelText: l10n.nutritionFoodName,
                    prefixIcon: const Icon(Icons.restaurant_rounded),
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                      ? l10n.nutritionFoodNameRequired
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _sugarController,
                  enabled: !_saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.nutritionSugarGrams,
                    prefixIcon: const Icon(Icons.cake_outlined),
                  ),
                  validator: (value) {
                    final number = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );
                    if (number == null || number < 0 || number > 10000) {
                      return l10n.nutritionSugarInvalid;
                    }
                    return null;
                  },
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
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _mealType = value);
                          }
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
                  enabled: !_saving,
                  maxLines: 2,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: l10n.nutritionNoteOptional,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 4),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.tune_rounded),
                        title: Text(
                          l10n.nutritionMoreNutrition,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        trailing: Icon(
                          _showMore
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                        onTap: _saving
                            ? null
                            : () => setState(() => _showMore = !_showMore),
                      ),
                      if (_showMore) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _portionController,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText:
                                            l10n.nutritionPortionGramsOptional,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _caloriesController,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText:
                                            l10n.nutritionCaloriesOptional,
                                      ),
                                      validator: (value) =>
                                          _validateNonNegative(
                                            value,
                                            l10n.errorValidation,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _proteinController,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText:
                                            l10n.nutritionProteinOptional,
                                      ),
                                      validator: (value) =>
                                          _validateNonNegative(
                                            value,
                                            l10n.errorValidation,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _carbsController,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText:
                                            l10n.nutritionCarbsOptional,
                                      ),
                                      validator: (value) =>
                                          _validateNonNegative(
                                            value,
                                            l10n.errorValidation,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _fatController,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: l10n.nutritionFatOptional,
                                      ),
                                      validator: (value) =>
                                          _validateNonNegative(
                                            value,
                                            l10n.errorValidation,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _fiberController,
                                      enabled: !_saving,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: l10n.nutritionFiberOptional,
                                      ),
                                      validator: (value) =>
                                          _validateNonNegative(
                                            value,
                                            l10n.errorValidation,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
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
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(l10n.nutritionSaveMeal),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
