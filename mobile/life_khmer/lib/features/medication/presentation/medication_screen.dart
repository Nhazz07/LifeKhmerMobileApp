import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/medication_repository.dart';
import '../domain/medication_models.dart';

class MedicationScreen extends ConsumerStatefulWidget {
  const MedicationScreen({super.key});

  @override
  ConsumerState<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends ConsumerState<MedicationScreen> {
  String? _loggingId;

  Future<void> _openAddSheet() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddMedicationSheet(),
    );
    if (created == true && mounted) {
      showAppSnackBar(context, context.l10n.medCreateSuccess);
    }
  }

  Future<void> _markTaken(Medication medication) async {
    if (_loggingId != null) return;
    setState(() => _loggingId = medication.id);
    try {
      await ref.read(medicationRepositoryProvider).recordLogTaken(medication);
      ref.invalidate(medicationLogsProvider);
      if (mounted) showAppSnackBar(context, context.l10n.medLogSuccess);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, context.l10n.messageFor(error), error: true);
      }
    } finally {
      if (mounted) setState(() => _loggingId = null);
    }
  }

  Future<void> _deleteMedication(Medication medication) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.medDeleteTitle),
        content: Text(l10n.medDeleteConfirm),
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
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(medicationRepositoryProvider).delete(medication.id);
      ref.invalidate(medicationsProvider);
      ref.invalidate(medicationLogsProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) showAppSnackBar(context, l10n.commonSuccess);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, l10n.messageFor(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final medications = ref.watch(medicationsProvider);
    final logs = ref.watch(medicationLogsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(l10n.medTitle),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(medicationsProvider);
            ref.invalidate(medicationLogsProvider);
            await Future.wait([
              ref.read(medicationsProvider.future),
              ref.read(medicationLogsProvider.future),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              FilledButton.icon(
                onPressed: _openAddSheet,
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.medAdd),
              ),
              const SizedBox(height: 22),
              SectionHeader(title: l10n.medToday),
              const SizedBox(height: 10),
              medications.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(medicationsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: EmptyState(
                        icon: Icons.medication_outlined,
                        title: l10n.medNoActive,
                        message: l10n.medAdd,
                      ),
                    );
                  }
                  final sorted = items.toList()
                    ..sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0));
                  return Column(
                    children: sorted
                        .map(
                          (medication) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _MedicationCard(
                              medication: medication,
                              logging: _loggingId == medication.id,
                              onTaken: medication.active
                                  ? () => _markTaken(medication)
                                  : null,
                              onDelete: () => _deleteMedication(medication),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 22),
              SectionHeader(title: l10n.medLogsTitle),
              const SizedBox(height: 10),
              logs.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(medicationLogsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          AppIconBadge(
                            icon: Icons.history_rounded,
                            color: scheme.onSurfaceVariant,
                            size: 40,
                            iconSize: 20,
                            radius: 12,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.medNoLogs,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                AppIconBadge(
                                  icon: Icons.check_circle_outline_rounded,
                                  color: scheme.primary,
                                  size: 36,
                                  iconSize: 18,
                                  radius: 11,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        items[i].medicationName ?? '',
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${l10n.medTakenAt}: ${formatDateTime(items[i].takenAt ?? items[i].scheduledTime)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primary.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    l10n.medicationLogStatusName(
                                      items[i].status,
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i != items.length - 1) const Divider(height: 1),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard({
    required this.medication,
    required this.logging,
    required this.onTaken,
    required this.onDelete,
  });

  final Medication medication;
  final bool logging;
  final VoidCallback? onTaken;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconBadge(
                icon: Icons.medication_rounded,
                color: scheme.primary,
                size: 44,
                iconSize: 22,
                radius: 14,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medication.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${medication.dosage} • ${medication.frequency}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (medication.instructions != null &&
                        medication.instructions!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          medication.instructions!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    if (medication.startDate != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.medStartDate}: ${medication.startDate}'
                        '${medication.endDate != null ? ' • ${l10n.medEndDate}: ${medication.endDate}' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 32,
                height: 32,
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
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: medication.active
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              l10n.medicationActiveLabel(medication),
              style: theme.textTheme.labelSmall?.copyWith(
                color: medication.active
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (onTaken != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: logging ? null : onTaken,
                icon: logging
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onSecondaryContainer,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(l10n.medLogTaken),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddMedicationSheet extends ConsumerStatefulWidget {
  const _AddMedicationSheet();

  @override
  ConsumerState<_AddMedicationSheet> createState() =>
      _AddMedicationSheetState();
}

class _AddMedicationSheetState extends ConsumerState<_AddMedicationSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _dosageController = TextEditingController();
  final _frequencyController = TextEditingController();
  final _instructionsController = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(_startDate)) {
          _endDate = null;
        }
      });
    }
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _endDate = picked);
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(medicationRepositoryProvider)
          .create(
            name: _nameController.text,
            dosage: _dosageController.text,
            frequency: _frequencyController.text,
            instructions: _instructionsController.text,
            startDate: _startDate,
            endDate: _endDate,
          );
      ref.invalidate(medicationsProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) Navigator.of(context).pop(true);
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
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHeader(title: l10n.medAdd),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: l10n.medName,
                  prefixIcon: const Icon(Icons.medication_outlined),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.medNameRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _dosageController,
                decoration: InputDecoration(
                  labelText: l10n.medDosage,
                  prefixIcon: const Icon(Icons.straighten_rounded),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.medDosageRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _frequencyController,
                decoration: InputDecoration(
                  labelText: l10n.medFrequency,
                  prefixIcon: const Icon(Icons.repeat_rounded),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.medFrequencyRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _instructionsController,
                maxLines: 2,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: l10n.medInstructions,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 6),
              AppCard(
                padding: const EdgeInsets.all(6),
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      leading: AppIconBadge(
                        icon: Icons.event_available_outlined,
                        color: scheme.primary,
                        size: 36,
                        iconSize: 18,
                        radius: 11,
                      ),
                      title: Text(l10n.medStartDate),
                      subtitle: Text(
                        formatDate(_startDate),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: _saving ? null : _pickStart,
                        child: Text(l10n.apptChangeDateTime),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      leading: AppIconBadge(
                        icon: Icons.event_busy_outlined,
                        color: scheme.onSurfaceVariant,
                        size: 36,
                        iconSize: 18,
                        radius: 11,
                      ),
                      title: Text(l10n.medEndDate),
                      subtitle: Text(
                        _endDate == null
                            ? l10n.commonOptional
                            : formatDate(_endDate!),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: _endDate == null
                          ? TextButton(
                              onPressed: _saving ? null : _pickEnd,
                              child: Text(l10n.commonSelectDate),
                            )
                          : IconButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _endDate = null),
                              icon: const Icon(Icons.close_rounded),
                            ),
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
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(l10n.commonSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
