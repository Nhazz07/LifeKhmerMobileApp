import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation/auth_gate_service.dart';
import '../../../app/theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../localization/generated/app_localizations.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../profile/data/profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(
    BuildContext context,
    WidgetRef ref, {
    required bool allDevices,
  }) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.authSignOut),
        content: Text(l10n.authSignOutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.authSignOut),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      if (allDevices) {
        await ref.read(authControllerProvider.notifier).logoutAll();
      } else {
        await ref.read(authControllerProvider.notifier).logout();
      }
      ref.read(authGateServiceProvider).clear();
      if (context.mounted) context.go('/login');
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, l10n.messageFor(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final auth = ref.watch(authControllerProvider);
    if (!auth.isAuthenticated) {
      return const _GuestProfileView();
    }
    final profile = ref.watch(profileProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileProvider);
            await ref.read(profileProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              AppPageHeader(
                title: l10n.profileTitle,
                subtitle: l10n.profileSubtitle,
                trailing: IconButton(
                  tooltip: l10n.settingsTitle,
                  onPressed: () => context.push('/settings'),
                  style: IconButton.styleFrom(
                    backgroundColor: scheme.surfaceContainerLow,
                    foregroundColor: scheme.onSurface,
                    minimumSize: const Size(46, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  icon: const Icon(Icons.settings_outlined, size: 21),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: profile.when(
                  loading: () => LoadingView(message: l10n.commonLoading),
                  error: (error, _) => ErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(profileProvider),
                  ),
                  data: (user) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProfileHeader(user: user),
                      const SizedBox(height: 22),
                      SectionHeader(title: l10n.profileAccountSection),
                      const SizedBox(height: 10),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            _InfoRow(
                              icon: Icons.mail_outline_rounded,
                              label: l10n.authEmail,
                              value: user.email ?? l10n.profileNotSet,
                            ),
                            const Divider(height: 1),
                            _InfoRow(
                              icon: Icons.cake_outlined,
                              label: l10n.authDateOfBirth,
                              value: user.dateOfBirth == null
                                  ? l10n.profileNotSet
                                  : _formatStoredDate(user.dateOfBirth!),
                            ),
                            const Divider(height: 1),
                            _InfoRow(
                              icon: Icons.language_rounded,
                              label: l10n.profilePreferredLanguage,
                              value: _languageLabel(
                                l10n,
                                user.preferredLanguage,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      SectionHeader(title: l10n.profileHealthSection),
                      const SizedBox(height: 10),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            _InfoRow(
                              icon: Icons.person_outline_rounded,
                              label: l10n.profileGender,
                              value:
                                  (user.gender == null ||
                                      user.gender!.trim().isEmpty)
                                  ? l10n.profileNotSet
                                  : user.gender!,
                            ),
                            const Divider(height: 1),
                            _InfoRow(
                              icon: Icons.height_rounded,
                              label: l10n.profileHeight,
                              value: user.heightCm == null
                                  ? l10n.profileNotSet
                                  : '${user.heightCm!.toStringAsFixed(1)} cm',
                            ),
                            const Divider(height: 1),
                            _InfoRow(
                              icon: Icons.monitor_weight_outlined,
                              label: l10n.profileWeight,
                              value: user.weightKg == null
                                  ? l10n.profileNotSet
                                  : '${user.weightKg!.toStringAsFixed(1)} kg',
                            ),
                            const Divider(height: 1),
                            _InfoRow(
                              icon: Icons.cake_outlined,
                              label: l10n.profileDailySugarLimit,
                              value:
                                  '${user.dailySugarLimitG.toStringAsFixed(0)} ${l10n.commonGrams}',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      SectionHeader(title: l10n.profileFamilyTitle),
                      const SizedBox(height: 10),
                      AppCard(
                        onTap: () => context.push('/family'),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            AppIconBadge(
                              icon: Icons.family_restroom_rounded,
                              color: scheme.primary,
                              size: 40,
                              iconSize: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.familyTitle,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.profileFamilySubtitle,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.outline,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        onPressed: () => context.push('/profile/edit'),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.commonEdit),
                      ),
                      const SizedBox(height: 14),
                      AppCard(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            _ActionTile(
                              icon: Icons.settings_outlined,
                              label: l10n.settingsTitle,
                              onTap: () => context.push('/settings'),
                            ),
                            const Divider(height: 1),
                            _ActionTile(
                              icon: Icons.logout_rounded,
                              label: l10n.authSignOut,
                              color: scheme.error,
                              onTap: () =>
                                  _signOut(context, ref, allDevices: false),
                            ),
                            const Divider(height: 1),
                            _ActionTile(
                              icon: Icons.devices_rounded,
                              label: l10n.authSignOutAll,
                              color: scheme.error,
                              onTap: () =>
                                  _signOut(context, ref, allDevices: true),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatStoredDate(String value) {
    final parsed = DateTime.tryParse(value);
    return parsed == null ? value : formatDate(parsed);
  }

  String _languageLabel(AppLocalizations l10n, String code) {
    return switch (code) {
      'km' => l10n.settingsLanguageKm,
      'en' => l10n.settingsLanguageEn,
      _ => code,
    };
  }
}

class _GuestProfileView extends StatelessWidget {
  const _GuestProfileView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            AppPageHeader(
              title: l10n.profileTitle,
              subtitle: l10n.guestModeBanner,
              trailing: IconButton(
                tooltip: l10n.settingsTitle,
                onPressed: () => context.push('/settings'),
                style: IconButton.styleFrom(
                  backgroundColor: scheme.surfaceContainerLow,
                  foregroundColor: scheme.onSurface,
                  minimumSize: const Size(46, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                icon: const Icon(Icons.settings_outlined, size: 21),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        AppIconBadge(
                          icon: Icons.person_outline_rounded,
                          color: scheme.primary,
                          size: 76,
                          iconSize: 38,
                          radius: 26,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.guestAuthRequiredTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.guestAuthRequiredBody,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () => context.go('/login'),
                          child: Text(l10n.authSignIn),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => context.go('/register'),
                          child: Text(l10n.authSignUp),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    onTap: () => context.push('/settings'),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        AppIconBadge(
                          icon: Icons.settings_outlined,
                          color: scheme.primary,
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
                                l10n.settingsTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.settingsGuestNote,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: scheme.outline,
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
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = user.fullName.trim().isEmpty
        ? '?'
        : String.fromCharCode(user.fullName.trim().runes.first).toUpperCase();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDeep.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: const BoxDecoration(gradient: AppColors.brandGradient),
          child: Stack(
            children: [
              Positioned(
                right: -34,
                top: -44,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
              Positioned(
                left: -40,
                bottom: -70,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        initial,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (user.email != null && user.email!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              user.email!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.82),
                              ),
                            ),
                          ],
                        ],
                      ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppIconBadge(
            icon: icon,
            color: scheme.primary,
            size: 36,
            iconSize: 18,
            radius: 11,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = color ?? scheme.primary;
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      leading: AppIconBadge(
        icon: icon,
        color: accent,
        size: 38,
        iconSize: 18,
        radius: 11,
      ),
      title: Text(
        label,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: scheme.outline),
    );
  }
}
