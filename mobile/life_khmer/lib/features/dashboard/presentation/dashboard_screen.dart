import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/food_localization.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/food_image.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../authentication/presentation/splash_screen.dart';
import '../../health/domain/health_measurement.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_models.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth.isInitializing) return const SplashScreen();
    if (auth.status == AuthStatus.authenticated) {
      return const AuthenticatedDashboard();
    }
    return const GuestDashboard();
  }
}

class GuestDashboard extends ConsumerWidget {
  const GuestDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final isKhmer = locale.languageCode == 'km';
    final guestInfo = ref.watch(guestDashboardInfoProvider);
    final tips = ref.watch(healthTipsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(guestDashboardInfoProvider);
        ref.invalidate(healthTipsProvider);
        await ref
            .read(guestDashboardInfoProvider.future)
            .catchError(
              (_) => GuestDashboardInfo(
                appName: l10n.appName,
                tagline: l10n.appTagline,
                features: const [],
                callToAction: '',
              ),
            );
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      l10n.appTagline,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.navSettings,
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer.withValues(
                alpha: 0.6,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.explore_outlined,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.guestModeBanner,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: Text(l10n.guestSignInAction),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(22),
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.spa_outlined,
                  size: 38,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.guestWelcomeTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                guestInfo.when(
                  data: (info) => Text(
                    !isKhmer && info.tagline.isNotEmpty
                        ? info.tagline
                        : l10n.guestWelcomeSubtitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  loading: () => Text(
                    l10n.guestWelcomeSubtitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  error: (_, _) => Text(
                    l10n.guestWelcomeSubtitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => context.go('/nutrition'),
                  icon: const Icon(Icons.restaurant_menu_rounded),
                  label: Text(l10n.guestExploreButton),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => context.go('/login'),
                  child: Text(l10n.guestLoginPrompt),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.dashGuestToolsTitle),
          const SizedBox(height: 8),
          AppCard(
            onTap: () => context.go('/nutrition'),
            child: _FeatureRow(
              icon: Icons.menu_book_rounded,
              title: l10n.guestFeatureCatalogTitle,
              body: l10n.guestFeatureCatalogBody,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.go('/login'),
            child: _FeatureRow(
              icon: Icons.monitor_heart_rounded,
              title: l10n.guestFeatureHealthTitle,
              body: l10n.guestFeatureHealthBody,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            onTap: () => context.go('/login'),
            child: _FeatureRow(
              icon: Icons.document_scanner_rounded,
              title: l10n.scanTitle,
              body: l10n.scanSubtitle,
            ),
          ),
          const SizedBox(height: 24),
          tips.when(
            data: (items) {
              if (items.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: l10n.guestHealthTips),
                  const SizedBox(height: 8),
                  ...items.map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.lightbulb_outline_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tip.localizedTitle(locale.languageCode),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    tip.localizedDescription(
                                      locale.languageCode,
                                    ),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/register'),
                    child: Text(l10n.authSignUp),
                  ),
                ],
              );
            },
            loading: () => const SizedBox(height: 24),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.chevron_right, color: theme.colorScheme.outline),
      ],
    );
  }
}

class AuthenticatedDashboard extends ConsumerWidget {
  const AuthenticatedDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final summary = ref.watch(dashboardSummaryProvider);
    return summary.when(
      loading: () => LoadingView(message: l10n.commonLoading),
      error: (error, _) => ErrorView(
        error: error,
        onRetry: () => ref.invalidate(dashboardSummaryProvider),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardSummaryProvider);
          await ref.read(dashboardSummaryProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.dashGreeting}, ${data.fullName}',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.dashToday,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.dashSettings,
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _CaloriesCard(summary: data),
            const SizedBox(height: 20),
            SectionHeader(title: l10n.dashQuickActions),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                _QuickAction(
                  icon: Icons.restaurant_rounded,
                  label: l10n.dashLogMeal,
                  onTap: () => context.go('/nutrition/diary'),
                ),
                _QuickAction(
                  icon: Icons.document_scanner_rounded,
                  label: l10n.dashScanFood,
                  onTap: () => context.go('/scan'),
                ),
                _QuickAction(
                  icon: Icons.monitor_heart_rounded,
                  label: l10n.dashAddMeasurement,
                  onTap: () => context.push('/health/add'),
                ),
                _QuickAction(
                  icon: Icons.healing_rounded,
                  label: l10n.dashLogSymptom,
                  onTap: () => context.push('/symptoms'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.dashLatestVitals,
              actionLabel: l10n.dashViewHealth,
              onAction: () => context.go('/health'),
            ),
            const SizedBox(height: 8),
            if (data.latestMeasurements.isEmpty)
              AppCard(
                child: Text(
                  l10n.dashNoRecordsYet,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              _VitalsGrid(measurements: data.latestMeasurements),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.dashToday,
              actionLabel: l10n.dashViewDiary,
              onAction: () => context.go('/nutrition/diary'),
            ),
            const SizedBox(height: 8),
            if (data.recentMeals.isEmpty)
              AppCard(
                child: Text(
                  l10n.dashNoMealsYet,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              AppCard(
                child: Column(
                  children: data.recentMeals
                      .map(
                        (meal) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              FoodImage(
                                foodName: meal.foodName,
                                width: 42,
                                height: 42,
                                borderRadius: 12,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      localizedFoodName(
                                        context,
                                        name: meal.foodName,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Text(
                                      '${l10n.mealTypeName(meal.mealType)} • ${formatTime(meal.consumedAt)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${meal.calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.dashMoreTools,
              actionLabel: l10n.dashViewAll,
              onAction: () => context.push('/appointments'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.medication_outlined, size: 18),
                  label: Text(l10n.dashMedications),
                  onPressed: () => context.push('/medications'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event_outlined, size: 18),
                  label: Text(l10n.dashAppointments),
                  onPressed: () => context.push('/appointments'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.sick_outlined, size: 18),
                  label: Text(l10n.dashSymptoms),
                  onPressed: () => context.push('/symptoms'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.menu_book_outlined, size: 18),
                  label: Text(l10n.dashExploreNutrition),
                  onPressed: () => context.go('/nutrition/catalog'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.dashActiveMeds,
              actionLabel: l10n.dashViewAll,
              onAction: () => context.push('/medications'),
            ),
            const SizedBox(height: 8),
            if (data.activeMedications.isEmpty)
              AppCard(
                child: Text(
                  l10n.medNoActive,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              AppCard(
                child: Column(
                  children: data.activeMedications
                      .map(
                        (med) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.medication_outlined,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      med.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Text(
                                      '${med.dosage} • ${med.frequency}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            const SizedBox(height: 20),
            SectionHeader(
              title: l10n.dashUpcomingAppointments,
              actionLabel: l10n.dashViewAll,
              onAction: () => context.push('/appointments'),
            ),
            const SizedBox(height: 8),
            if (data.upcomingAppointments.isEmpty)
              AppCard(
                child: Text(
                  l10n.dashNoUpcomingAppointments,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              ...data.upcomingAppointments
                  .take(3)
                  .map(
                    (appointment) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => context.push('/appointments'),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.event_available_rounded,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appointment.doctorName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${appointment.healthcareFacility} • ${formatDateTime(appointment.appointmentTime)}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _CaloriesCard extends ConsumerWidget {
  const _CaloriesCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final calories = summary.dailyNutrition.calories;
    final target = summary.targetCalories > 0 ? summary.targetCalories : 2000;
    final remaining = target - calories;
    final progress = calories / target;
    final proteinTarget = target * 0.2 / 4;
    final carbsTarget = target * 0.5 / 4;
    final fatTarget = target * 0.3 / 9;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.dashDailyCalories,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _CalorieStat(
                      label: l10n.dashConsumed,
                      value:
                          '${calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                    ),
                    const SizedBox(height: 6),
                    _CalorieStat(
                      label: l10n.dashTarget,
                      value: '${target.toStringAsFixed(0)} ${l10n.commonKcal}',
                    ),
                    const SizedBox(height: 6),
                    _CalorieStat(
                      label: l10n.dashRemaining,
                      value:
                          '${remaining < 0 ? 0 : remaining.toStringAsFixed(0)} ${l10n.commonKcal}',
                    ),
                  ],
                ),
              ),
              NutritionRing(
                value: progress,
                label: '${(progress * 100).clamp(0, 999).toStringAsFixed(0)}%',
                size: 120,
              ),
            ],
          ),
          const Divider(height: 28),
          Text(
            l10n.dashMacros,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          MacroBar(
            label: l10n.dashProtein,
            value: summary.dailyNutrition.protein,
            target: proteinTarget,
            color: theme.colorScheme.primary,
            unit: l10n.commonGrams,
          ),
          MacroBar(
            label: l10n.dashCarbs,
            value: summary.dailyNutrition.carbohydrates,
            target: carbsTarget,
            color: const Color(0xFFE9A23B),
            unit: l10n.commonGrams,
          ),
          MacroBar(
            label: l10n.dashFat,
            value: summary.dailyNutrition.fat,
            target: fatTarget,
            color: const Color(0xFFE07A5F),
            unit: l10n.commonGrams,
          ),
        ],
      ),
    );
  }
}

class _CalorieStat extends StatelessWidget {
  const _CalorieStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _VitalsGrid extends StatelessWidget {
  const _VitalsGrid({required this.measurements});

  final Map<String, HealthMeasurement> measurements;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entries = measurements.values.toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.75,
      ),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final item = entries[index];
        final String value;
        if (item.type == MeasurementType.bloodPressure &&
            item.secondaryValue != null) {
          value =
              '${item.value.toStringAsFixed(0)}/${item.secondaryValue!.toStringAsFixed(0)} ${item.unit}';
        } else {
          value = '${item.value.toStringAsFixed(1)} ${item.unit}';
        }
        return AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l10n.measurementTypeName(item.type),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        );
      },
    );
  }
}
