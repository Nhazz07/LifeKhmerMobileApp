import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/food_localization.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/food_image.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/nutrition_repository.dart';

class FoodDetailScreen extends ConsumerWidget {
  const FoodDetailScreen({super.key, required this.foodId});

  final String foodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final food = ref.watch(foodDetailProvider(foodId));
    final authenticated = ref.watch(authControllerProvider).isAuthenticated;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/nutrition/catalog'),
        title: Text(l10n.nutritionFoodDetails),
      ),
      body: SafeArea(
        child: food.when(
          loading: () => LoadingView(message: l10n.commonLoading),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(foodDetailProvider(foodId)),
          ),
          data: (item) {
            final displayName = localizedFoodName(
              context,
              name: item.name,
              nameKm: item.nameKm,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                FoodImage(
                  foodName: item.name,
                  width: double.infinity,
                  height: 210,
                  borderRadius: 24,
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.nutritionPer100g,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer.withValues(
                            alpha: 0.55,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            const AppIconBadge(
                              icon: Icons.local_fire_department_rounded,
                              color: AppColors.amber,
                              size: 50,
                              iconSize: 26,
                              radius: 16,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '${item.caloriesPer100g.toStringAsFixed(0)} ${l10n.commonKcal}',
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    l10n.nutritionPer100g,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(title: l10n.dashMacros),
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      _MacroRow(
                        label: l10n.dashProtein,
                        value: item.proteinPer100g,
                        color: scheme.primary,
                      ),
                      const Divider(height: 1),
                      _MacroRow(
                        label: l10n.dashCarbs,
                        value: item.carbohydratesPer100g,
                        color: AppColors.amber,
                      ),
                      const Divider(height: 1),
                      _MacroRow(
                        label: l10n.nutritionSugar,
                        value: item.sugarPer100g,
                        color: AppColors.violet,
                      ),
                      const Divider(height: 1),
                      _MacroRow(
                        label: l10n.dashFat,
                        value: item.fatPer100g,
                        color: AppColors.coral,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () =>
                      context.push('/nutrition/foods/${item.id}/add'),
                  icon: Icon(
                    authenticated ? Icons.add_rounded : Icons.lock_outline,
                  ),
                  label: Text(
                    authenticated
                        ? l10n.nutritionAddToDiary
                        : l10n.guestSignInAction,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              '${value.toStringAsFixed(1)} ${l10n.commonGrams}',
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
