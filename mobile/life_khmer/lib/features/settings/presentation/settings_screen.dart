import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_base_url_controller.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/server_url_dialog.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../presentation/settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = ref.watch(settingsProvider);
    final isGuest = ref.watch(authControllerProvider).isGuest;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(l10n.settingsTitle),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Text(
              l10n.settingsSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            if (isGuest) ...[
              const SizedBox(height: 12),
              AppNotice(
                icon: Icons.info_outline_rounded,
                message: l10n.settingsGuestNote,
                color: scheme.secondary,
              ),
            ],
            const SizedBox(height: 22),
            SectionHeader(title: l10n.settingsLanguage),
            const SizedBox(height: 4),
            Text(
              l10n.settingsLanguageSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  _SelectionTile(
                    icon: Icons.translate_rounded,
                    label: l10n.settingsLanguageEn,
                    selected: settings.locale.languageCode == 'en',
                    onTap: () => _selectLanguage(context, ref, 'en'),
                  ),
                  const Divider(height: 1),
                  _SelectionTile(
                    icon: Icons.translate_rounded,
                    label: l10n.settingsLanguageKm,
                    selected: settings.locale.languageCode == 'km',
                    onTap: () => _selectLanguage(context, ref, 'km'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: l10n.settingsAppearance),
            const SizedBox(height: 4),
            Text(
              l10n.settingsThemeSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  _SelectionTile(
                    icon: Icons.brightness_auto_rounded,
                    label: l10n.settingsThemeSystem,
                    selected: settings.themeMode == ThemeMode.system,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(ThemeMode.system),
                  ),
                  const Divider(height: 1),
                  _SelectionTile(
                    icon: Icons.light_mode_outlined,
                    label: l10n.settingsThemeLight,
                    selected: settings.themeMode == ThemeMode.light,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(ThemeMode.light),
                  ),
                  const Divider(height: 1),
                  _SelectionTile(
                    icon: Icons.dark_mode_outlined,
                    label: l10n.settingsThemeDark,
                    selected: settings.themeMode == ThemeMode.dark,
                    onTap: () => ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(ThemeMode.dark),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: l10n.settingsServer),
            const SizedBox(height: 4),
            Text(
              l10n.settingsServerSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.all(6),
              child: ListTile(
                onTap: () => showServerUrlDialog(context, ref),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                leading: AppIconBadge(
                  icon: Icons.dns_outlined,
                  color: scheme.primary,
                  size: 38,
                  iconSize: 19,
                  radius: 11,
                ),
                title: Text(
                  l10n.settingsServerUrl,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  ref.watch(apiBaseUrlProvider),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.outline,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: l10n.settingsAbout),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppBrandMark(size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.appName,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              l10n.appTagline,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          l10n.settingsVersion,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.settingsAboutSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppIconBadge(
                        icon: Icons.shield_outlined,
                        color: scheme.primary,
                        size: 36,
                        iconSize: 18,
                        radius: 11,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.settingsPrivacy,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.settingsPrivacyBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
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

  Future<void> _selectLanguage(
    BuildContext context,
    WidgetRef ref,
    String code,
  ) async {
    final current = ref.read(settingsProvider).locale.languageCode;
    if (current == code) return;
    await ref.read(settingsProvider.notifier).setLanguage(code);
    if (context.mounted) {
      showAppSnackBar(context, context.l10n.settingsLanguageChanged);
    }
  }
}

class _SelectionTile extends StatelessWidget {
  const _SelectionTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListTile(
      onTap: onTap,
      selected: selected,
      tileColor: selected
          ? scheme.primary.withValues(alpha: 0.07)
          : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      leading: AppIconBadge(
        icon: icon,
        color: selected ? scheme.primary : scheme.onSurfaceVariant,
        size: 36,
        iconSize: 18,
        radius: 11,
      ),
      title: Text(
        label,
        style: theme.textTheme.bodyLarge?.copyWith(
          color: selected ? scheme.primary : scheme.onSurface,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      trailing: Icon(
        selected
            ? Icons.check_circle_rounded
            : Icons.radio_button_unchecked_rounded,
        size: 22,
        color: selected ? scheme.primary : scheme.outline,
      ),
    );
  }
}
