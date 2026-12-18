import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/nutrition_repository.dart';

class FoodDetailScreen extends ConsumerWidget {
  const FoodDetailScreen({super.key, required this.foodId});

  final String foodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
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
          data: (item) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.restaurant_menu_rounded,
                            color: theme.colorScheme.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.nutritionPer100g,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Column(
                        children: [
                          Text(
                            item.caloriesPer100g.toStringAsFixed(0),
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '${l10n.commonKcal} ${l10n.nutritionPer100g}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionHeader(title: l10n.dashMacros),
              const SizedBox(height: 8),
              _MacroTile(
                label: l10n.dashProtein,
                value: item.proteinPer100g,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 10),
              _MacroTile(
                label: l10n.dashCarbs,
                value: item.carbohydratesPer100g,
                color: const Color(0xFFE9A23B),
              ),
              const SizedBox(height: 10),
              _MacroTile(
                label: l10n.dashFat,
                value: item.fatPer100g,
                color: const Color(0xFFE07A5F),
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
          ),
        ),
      ),
    );
  }
}

class _MacroTile extends StatelessWidget {
  const _MacroTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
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
          Text(
            '${value.toStringAsFixed(1)} ${l10nGrams(context)}',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  String l10nGrams(BuildContext context) => context.l10n.commonGrams;
}
