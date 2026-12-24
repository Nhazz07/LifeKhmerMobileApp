import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../health/data/health_repository.dart';
import '../../health/domain/health_measurement.dart';
import '../data/family_repository.dart';
import '../domain/family_member.dart';

class FamilyMemberDetailScreen extends ConsumerWidget {
  const FamilyMemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  Future<void> _deleteMeasurement(
    BuildContext context,
    WidgetRef ref,
    HealthMeasurement item,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.healthDeleteTitle),
        content: Text(l10n.healthDeleteConfirm),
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
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(healthRepositoryProvider).delete(item.id);
      ref.invalidate(familyMemberMeasurementsProvider(memberId));
      if (context.mounted) showAppSnackBar(context, l10n.commonSuccess);
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, l10n.messageFor(error), error: true);
      }
    }
  }

  Future<void> _deleteMember(
    BuildContext context,
    WidgetRef ref,
    FamilyMember member,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.familyDeleteTitle),
        content: Text(l10n.familyDeleteConfirm),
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
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(familyRepositoryProvider).delete(member.id);
      ref.invalidate(familyMembersProvider);
      if (!context.mounted) return;
      showAppSnackBar(context, l10n.familyDeleteSuccess);
      context.go('/family');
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
    final memberAsync = ref.watch(familyMemberProvider(memberId));
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/family'),
        title: Text(l10n.familyMemberDetails),
      ),
      body: SafeArea(
        child: memberAsync.when(
          loading: () => LoadingView(message: l10n.commonLoading),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () => ref.invalidate(familyMemberProvider(memberId)),
          ),
          data: (member) {
            final measurementsAsync = ref.watch(
              familyMemberMeasurementsProvider(memberId),
            );
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(familyMemberProvider(memberId));
                ref.invalidate(familyMemberMeasurementsProvider(memberId));
                await Future.wait([
                  ref.read(familyMemberProvider(memberId).future),
                  ref.read(familyMemberMeasurementsProvider(memberId).future),
                ]);
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _MemberHeader(
                    member: member,
                    onEdit: () => context.push('/family/${member.id}/edit'),
                    onDelete: () => _deleteMember(context, ref, member),
                  ),
                  const SizedBox(height: 22),
                  measurementsAsync.when(
                    loading: () => LoadingView(message: l10n.commonLoading),
                    error: (error, _) => ErrorView(
                      error: error,
                      onRetry: () => ref.invalidate(
                        familyMemberMeasurementsProvider(memberId),
                      ),
                    ),
                    data: (items) {
                      final latestByType = <MeasurementType, HealthMeasurement>{};
                      for (final item in items) {
                        latestByType.putIfAbsent(item.type, () => item);
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SectionHeader(title: l10n.familyLatest),
                          const SizedBox(height: 10),
                          if (latestByType.isEmpty)
                            AppCard(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                l10n.familyNoMeasurements,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          else
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 1.4,
                                  ),
                              itemCount: latestByType.length,
                              itemBuilder: (context, index) {
                                final item = latestByType.values.elementAt(
                                  index,
                                );
                                return _LatestCard(item: item);
                              },
                            ),
                          const SizedBox(height: 22),
                          SectionHeader(
                            title: l10n.familyHistory,
                            actionLabel: l10n.familyAddMeasurement,
                            onAction: () => context.push(
                              '/family/${member.id}/measurements/add',
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (items.isEmpty)
                            AppCard(
                              padding: EdgeInsets.zero,
                              child: EmptyState(
                                icon: Icons.monitor_heart_outlined,
                                title: l10n.familyNoMeasurements,
                                message: l10n.familySubtitle,
                              ),
                            )
                          else
                            AppCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0; i < items.length; i++) ...[
                                    _MeasurementRow(
                                      item: items[i],
                                      onDelete: () => _deleteMeasurement(
                                        context,
                                        ref,
                                        items[i],
                                      ),
                                    ),
                                    if (i != items.length - 1)
                                      const Divider(height: 1),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MemberHeader extends StatelessWidget {
  const _MemberHeader({
    required this.member,
    required this.onEdit,
    required this.onDelete,
  });

  final FamilyMember member;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final initial = member.fullName.trim().isEmpty
        ? '?'
        : String.fromCharCode(member.fullName.trim().runes.first).toUpperCase();
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: scheme.primary.withValues(alpha: 0.14),
                child: Text(
                  initial,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.fullName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      member.relationship,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.commonEdit,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: l10n.commonDelete,
                onPressed: onDelete,
                style: IconButton.styleFrom(foregroundColor: scheme.error),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          const Divider(height: 26),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                icon: Icons.cake_outlined,
                label: member.dateOfBirth == null
                    ? l10n.profileNotSet
                    : formatDate(DateTime.tryParse(member.dateOfBirth!) ?? DateTime.now()),
              ),
              if (member.gender != null && member.gender!.trim().isNotEmpty)
                _InfoPill(icon: Icons.wc_outlined, label: member.gender!),
              _InfoPill(
                icon: Icons.cake_outlined,
                label:
                    '${l10n.familySugarLimit}: ${member.dailySugarLimitG.toStringAsFixed(0)} ${l10n.commonGrams}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.push(
                '/family/${member.id}/measurements/add',
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.familyAddMeasurement),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestCard extends StatelessWidget {
  const _LatestCard({required this.item});

  final HealthMeasurement item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = _colorForType(item.type, scheme);
    final value =
        item.type == MeasurementType.bloodPressure &&
            item.secondaryValue != null
        ? '${item.value.toStringAsFixed(0)}/${item.secondaryValue!.toStringAsFixed(0)} ${item.unit}'
        : '${item.value.toStringAsFixed(1)} ${item.unit}';
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: _iconForType(item.type),
                color: color,
                size: 28,
                iconSize: 15,
                radius: 9,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  l10n.measurementTypeName(item.type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            formatDate(item.recordedAt),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MeasurementRow extends StatelessWidget {
  const _MeasurementRow({required this.item, required this.onDelete});

  final HealthMeasurement item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value =
        item.type == MeasurementType.bloodPressure &&
            item.secondaryValue != null
        ? '${item.value.toStringAsFixed(0)}/${item.secondaryValue!.toStringAsFixed(0)} ${item.unit}'
        : '${item.value.toStringAsFixed(1)} ${item.unit}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: _iconForType(item.type),
            color: _colorForType(item.type, scheme),
            size: 40,
            iconSize: 20,
            radius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.measurementTypeName(item.type),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      value,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${l10n.healthRecordedAt}: ${formatDateTime(item.recordedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(item.notes!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 34,
            height: 34,
            child: IconButton(
              tooltip: l10n.commonDelete,
              onPressed: onDelete,
              padding: EdgeInsets.zero,
              iconSize: 19,
              style: IconButton.styleFrom(foregroundColor: scheme.error),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _iconForType(MeasurementType type) => switch (type) {
  MeasurementType.weight => Icons.monitor_weight_outlined,
  MeasurementType.height => Icons.height_rounded,
  MeasurementType.bloodPressure => Icons.favorite_border_rounded,
  MeasurementType.heartRate => Icons.monitor_heart_outlined,
  MeasurementType.temperature => Icons.thermostat_outlined,
  MeasurementType.other => Icons.straighten_rounded,
};

Color _colorForType(MeasurementType type, ColorScheme scheme) => switch (type) {
  MeasurementType.weight => scheme.primary,
  MeasurementType.height => AppColors.blue,
  MeasurementType.bloodPressure => AppColors.coral,
  MeasurementType.heartRate => AppColors.rose,
  MeasurementType.temperature => AppColors.amber,
  MeasurementType.other => AppColors.violet,
};
