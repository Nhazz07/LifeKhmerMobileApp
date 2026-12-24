import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/family_repository.dart';
import '../domain/family_member.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final members = ref.watch(familyMembersProvider);
    return Scaffold(
      body: SafeArea(
        child: members.when(
          loading: () => Column(
            children: [
              AppPageHeader(
                title: l10n.familyTitle,
                subtitle: l10n.familySubtitle,
              ),
              Expanded(child: LoadingView(message: l10n.commonLoading)),
            ],
          ),
          error: (error, _) => Column(
            children: [
              AppPageHeader(
                title: l10n.familyTitle,
                subtitle: l10n.familySubtitle,
              ),
              Expanded(
                child: ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(familyMembersProvider),
                ),
              ),
            ],
          ),
          data: (items) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(familyMembersProvider);
              await ref.read(familyMembersProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                AppPageHeader(
                  title: l10n.familyTitle,
                  subtitle: l10n.familySubtitle,
                  trailing: IconButton.filled(
                    tooltip: l10n.familyAdd,
                    onPressed: () => context.push('/family/add'),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: items.isEmpty
                      ? AppCard(
                          padding: EdgeInsets.zero,
                          child: EmptyState(
                            icon: Icons.family_restroom_rounded,
                            title: l10n.familyNoMembers,
                            message: l10n.familyNoMembersBody,
                          ),
                        )
                      : Column(
                          children: items
                              .map(
                                (member) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _FamilyMemberCard(member: member),
                                ),
                              )
                              .toList(),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/family/add'),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.familyAdd),
      ),
    );
  }
}

class _FamilyMemberCard extends StatelessWidget {
  const _FamilyMemberCard({required this.member});

  final FamilyMember member;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final initial = member.fullName.trim().isEmpty
        ? '?'
        : String.fromCharCode(member.fullName.trim().runes.first).toUpperCase();
    return AppCard(
      onTap: () => context.push('/family/${member.id}'),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 25,
            backgroundColor: scheme.primary.withValues(alpha: 0.14),
            child: Text(
              initial,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.primary,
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
                  member.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  member.relationship,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.violet.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${l10n.familySugarLimit}: ${member.dailySugarLimitG.toStringAsFixed(0)} ${l10n.commonGrams}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.violet,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: scheme.outline),
        ],
      ),
    );
  }
}
