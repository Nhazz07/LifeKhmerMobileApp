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
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../authentication/presentation/splash_screen.dart';
import '../../appointment/domain/appointment_models.dart';
import '../../health/domain/health_measurement.dart';
import '../../medication/domain/medication_models.dart';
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          _HomeHeader(
            title: l10n.appName,
            subtitle: l10n.appTagline,
            showBrandMark: true,
            settingsTooltip: l10n.navSettings,
            onSettings: () => context.push('/settings'),
          ),
          const SizedBox(height: 18),
          AppNotice(
            icon: Icons.explore_outlined,
            message: l10n.guestModeBanner,
            actionLabel: l10n.guestSignInAction,
            onAction: () => context.go('/login'),
          ),
          const SizedBox(height: 16),
          _GuestHeroCard(
            title: l10n.guestWelcomeTitle,
            body: guestInfo.when(
              data: (info) => !isKhmer && info.tagline.isNotEmpty
                  ? info.tagline
                  : l10n.guestWelcomeSubtitle,
              loading: () => l10n.guestWelcomeSubtitle,
              error: (_, _) => l10n.guestWelcomeSubtitle,
            ),
            exploreLabel: l10n.guestExploreButton,
            signInLabel: l10n.guestLoginPrompt,
            onExplore: () => context.go('/nutrition'),
            onSignIn: () => context.go('/login'),
          ),
          const SizedBox(height: 26),
          SectionHeader(title: l10n.dashGuestToolsTitle),
          const SizedBox(height: 10),
          _FeatureLink(
            icon: Icons.menu_book_rounded,
            color: AppColors.emerald,
            title: l10n.guestFeatureCatalogTitle,
            body: l10n.guestFeatureCatalogBody,
            onTap: () => context.go('/nutrition'),
          ),
          const SizedBox(height: 12),
          _FeatureLink(
            icon: Icons.monitor_heart_rounded,
            color: AppColors.coral,
            title: l10n.guestFeatureHealthTitle,
            body: l10n.guestFeatureHealthBody,
            onTap: () => context.go('/login'),
          ),
          const SizedBox(height: 12),
          _FeatureLink(
            icon: Icons.document_scanner_rounded,
            color: AppColors.blue,
            title: l10n.scanTitle,
            body: l10n.scanSubtitle,
            onTap: () => context.go('/login'),
          ),
          const SizedBox(height: 26),
          tips.when(
            data: (items) {
              if (items.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: l10n.guestHealthTips),
                  const SizedBox(height: 10),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppIconBadge(
                                  icon: Icons.lightbulb_outline_rounded,
                                  color: AppColors.amber,
                                  size: 40,
                                  iconSize: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        items[i].localizedTitle(
                                          locale.languageCode,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        items[i].localizedDescription(
                                          locale.languageCode,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              height: 1.45,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i != items.length - 1) const Divider(height: 1),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/register'),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                    label: Text(l10n.authSignUp),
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.title,
    required this.subtitle,
    required this.onSettings,
    required this.settingsTooltip,
    this.showBrandMark = false,
    this.avatarInitial,
  });

  final String title;
  final String subtitle;
  final VoidCallback onSettings;
  final String settingsTooltip;
  final bool showBrandMark;
  final String? avatarInitial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final initial = avatarInitial;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (showBrandMark)
          const AppBrandMark(size: 46)
        else
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(
              (initial == null || initial.isEmpty) ? '?' : initial,
              style: theme.textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: settingsTooltip,
          onPressed: onSettings,
          style: IconButton.styleFrom(
            backgroundColor: scheme.surfaceContainerLow,
            foregroundColor: scheme.onSurfaceVariant,
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.8),
            ),
            minimumSize: const Size(44, 44),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.settings_outlined, size: 21),
        ),
      ],
    );
  }
}

class _GuestHeroCard extends StatelessWidget {
  const _GuestHeroCard({
    required this.title,
    required this.body,
    required this.exploreLabel,
    required this.signInLabel,
    required this.onExplore,
    required this.onSignIn,
  });

  final String title;
  final String body;
  final String exploreLabel;
  final String signInLabel;
  final VoidCallback onExplore;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
            spreadRadius: -6,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(top: -42, right: -30, child: _decorCircle(150, 0.1)),
          Positioned(bottom: -56, left: -36, child: _decorCircle(160, 0.07)),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.spa_outlined,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onExplore,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.emeraldDeep,
                  ),
                  icon: const Icon(Icons.restaurant_menu_rounded, size: 20),
                  label: Text(exploreLabel),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: onSignIn,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Text(signInLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorCircle(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }
}

class _FeatureLink extends StatelessWidget {
  const _FeatureLink({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(icon: icon, color: color, size: 46, iconSize: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 18,
              color: scheme.outline,
            ),
          ),
        ],
      ),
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
      data: (data) {
        final initial = _initialOf(data.fullName);
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dashboardSummaryProvider);
            await ref.read(dashboardSummaryProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              _HomeHeader(
                title: '${l10n.dashGreeting}, ${data.fullName}',
                subtitle: l10n.dashToday,
                avatarInitial: initial,
                settingsTooltip: l10n.dashSettings,
                onSettings: () => context.push('/settings'),
              ),
              const SizedBox(height: 18),
              _CaloriesCard(summary: data),
              const SizedBox(height: 24),
              SectionHeader(title: l10n.dashQuickActions),
              const SizedBox(height: 10),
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
                    color: AppColors.emerald,
                    label: l10n.dashLogMeal,
                    onTap: () => context.go('/nutrition/diary'),
                  ),
                  _QuickAction(
                    icon: Icons.document_scanner_rounded,
                    color: AppColors.blue,
                    label: l10n.dashScanFood,
                    onTap: () => context.go('/scan'),
                  ),
                  _QuickAction(
                    icon: Icons.monitor_heart_rounded,
                    color: AppColors.coral,
                    label: l10n.dashAddMeasurement,
                    onTap: () => context.push('/health/add'),
                  ),
                  _QuickAction(
                    icon: Icons.healing_rounded,
                    color: AppColors.amber,
                    label: l10n.dashLogSymptom,
                    onTap: () => context.push('/symptoms'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: l10n.dashLatestVitals,
                actionLabel: l10n.dashViewHealth,
                onAction: () => context.go('/health'),
              ),
              const SizedBox(height: 10),
              if (data.latestMeasurements.isEmpty)
                _EmptyHintCard(
                  icon: Icons.monitor_heart_outlined,
                  message: l10n.dashNoRecordsYet,
                )
              else
                _VitalsGrid(measurements: data.latestMeasurements),
              const SizedBox(height: 24),
              SectionHeader(
                title: l10n.dashToday,
                actionLabel: l10n.dashViewDiary,
                onAction: () => context.go('/nutrition/diary'),
              ),
              const SizedBox(height: 10),
              if (data.recentMeals.isEmpty)
                _EmptyHintCard(
                  icon: Icons.restaurant_outlined,
                  message: l10n.dashNoMealsYet,
                )
              else
                _MealsCard(meals: data.recentMeals),
              const SizedBox(height: 24),
              SectionHeader(title: l10n.dashMoreTools),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.35,
                children: [
                  _ToolTile(
                    icon: Icons.medication_outlined,
                    color: AppColors.rose,
                    label: l10n.dashMedications,
                    onTap: () => context.push('/medications'),
                  ),
                  _ToolTile(
                    icon: Icons.event_outlined,
                    color: AppColors.blue,
                    label: l10n.dashAppointments,
                    onTap: () => context.push('/appointments'),
                  ),
                  _ToolTile(
                    icon: Icons.sick_outlined,
                    color: AppColors.amber,
                    label: l10n.dashSymptoms,
                    onTap: () => context.push('/symptoms'),
                  ),
                  _ToolTile(
                    icon: Icons.menu_book_outlined,
                    color: AppColors.emerald,
                    label: l10n.dashExploreNutrition,
                    onTap: () => context.go('/nutrition/catalog'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: l10n.dashActiveMeds,
                actionLabel: l10n.dashViewAll,
                onAction: () => context.push('/medications'),
              ),
              const SizedBox(height: 10),
              if (data.activeMedications.isEmpty)
                _EmptyHintCard(
                  icon: Icons.medication_outlined,
                  message: l10n.medNoActive,
                )
              else
                _ActiveMedsCard(medications: data.activeMedications),
              const SizedBox(height: 24),
              SectionHeader(
                title: l10n.dashUpcomingAppointments,
                actionLabel: l10n.dashViewAll,
                onAction: () => context.push('/appointments'),
              ),
              const SizedBox(height: 10),
              if (data.upcomingAppointments.isEmpty)
                _EmptyHintCard(
                  icon: Icons.event_busy_outlined,
                  message: l10n.dashNoUpcomingAppointments,
                )
              else
                ...data.upcomingAppointments
                    .take(3)
                    .map(
                      (appointment) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _AppointmentTile(appointment: appointment),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }

  String _initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }
}

class _EmptyHintCard extends StatelessWidget {
  const _EmptyHintCard({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          AppIconBadge(icon: icon, size: 38, iconSize: 18, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CaloriesCard extends StatelessWidget {
  const _CaloriesCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final calories = summary.dailyNutrition.calories;
    final target = summary.targetCalories > 0 ? summary.targetCalories : 2000;
    final remaining = target - calories;
    final remainingValue = remaining < 0 ? 0.0 : remaining;
    final progress = calories / target;
    final proteinTarget = target * 0.2 / 4;
    final carbsTarget = target * 0.5 / 4;
    final fatTarget = target * 0.3 / 9;

    return AppCard(
      padding: const EdgeInsets.all(18),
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
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            calories.toStringAsFixed(0),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.commonKcal,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              NutritionRing(
                value: progress,
                label: '${(progress * 100).clamp(0, 999).toStringAsFixed(0)}%',
                size: 104,
                strokeWidth: 11,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CalorieStatTile(
                  label: l10n.dashConsumed,
                  value: calories.toStringAsFixed(0),
                  unit: l10n.commonKcal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CalorieStatTile(
                  label: l10n.dashTarget,
                  value: target.toStringAsFixed(0),
                  unit: l10n.commonKcal,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CalorieStatTile(
                  label: l10n.dashRemaining,
                  value: remainingValue.toStringAsFixed(0),
                  unit: l10n.commonKcal,
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dashMacros,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          MacroBar(
            label: l10n.dashProtein,
            value: summary.dailyNutrition.protein,
            target: proteinTarget,
            color: scheme.primary,
            unit: l10n.commonGrams,
          ),
          MacroBar(
            label: l10n.dashCarbs,
            value: summary.dailyNutrition.carbohydrates,
            target: carbsTarget,
            color: AppColors.amber,
            unit: l10n.commonGrams,
          ),
          MacroBar(
            label: l10n.dashFat,
            value: summary.dailyNutrition.fat,
            target: fatTarget,
            color: AppColors.coral,
            unit: l10n.commonGrams,
          ),
          MacroBar(
            label: l10n.nutritionDailySugar,
            value: summary.dailyNutrition.sugar,
            target: summary.dailyNutrition.dailySugarLimitG,
            color: summary.dailyNutrition.isSugarOverLimit
                ? scheme.error
                : AppColors.violet,
            unit: l10n.commonGrams,
          ),
        ],
      ),
    );
  }
}

class _CalorieStatTile extends StatelessWidget {
  const _CalorieStatTile({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$value $unit',
              maxLines: 1,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppIconBadge(icon: icon, color: color, size: 42, iconSize: 21),
              Icon(
                Icons.arrow_outward_rounded,
                size: 17,
                color: scheme.outline,
              ),
            ],
          ),
          const Spacer(),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.25,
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
        childAspectRatio: 1.55,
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
          onTap: () => context.go('/health'),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconBadge(
                    icon: _vitalIcon(item.type),
                    size: 34,
                    iconSize: 17,
                    radius: 11,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.measurementTypeName(item.type),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _vitalIcon(MeasurementType type) => switch (type) {
    MeasurementType.weight => Icons.monitor_weight_outlined,
    MeasurementType.height => Icons.height_rounded,
    MeasurementType.bloodPressure => Icons.favorite_border_rounded,
    MeasurementType.heartRate => Icons.monitor_heart_outlined,
    MeasurementType.temperature => Icons.thermostat_outlined,
    MeasurementType.other => Icons.straighten_rounded,
  };
}

class _MealsCard extends StatelessWidget {
  const _MealsCard({required this.meals});

  final List<RecentMeal> meals;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      onTap: () => context.go('/nutrition/diary'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < meals.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  FoodImage(
                    foodName: meals[i].foodName,
                    width: 46,
                    height: 46,
                    borderRadius: 13,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          localizedFoodName(context, name: meals[i].foodName),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.mealTypeName(meals[i].mealType)} • ${formatTime(meals[i].consumedAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${meals[i].calories.toStringAsFixed(0)} ${l10n.commonKcal}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i != meals.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      radius: 18,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          AppIconBadge(
            icon: icon,
            color: color,
            size: 38,
            iconSize: 19,
            radius: 12,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveMedsCard extends StatelessWidget {
  const _ActiveMedsCard({required this.medications});

  final List<Medication> medications;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      onTap: () => context.push('/medications'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < medications.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  const AppIconBadge(
                    icon: Icons.medication_outlined,
                    color: AppColors.rose,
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
                          medications[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${medications[i].dosage} • ${medications[i].frequency}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: scheme.outline,
                    size: 20,
                  ),
                ],
              ),
            ),
            if (i != medications.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      onTap: () => context.push('/appointments'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const AppIconBadge(
            icon: Icons.event_available_rounded,
            color: AppColors.blue,
            size: 42,
            iconSize: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.doctorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  appointment.healthcareFacility,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatDateTime(appointment.appointmentTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: scheme.outline, size: 20),
        ],
      ),
    );
  }
}
