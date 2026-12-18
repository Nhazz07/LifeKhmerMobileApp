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
              const SizedBox(height: 20),
              SectionHeader(title: l10n.medToday),
              const SizedBox(height: 8),
              medications.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(medicationsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.medication_outlined,
                      title: l10n.medNoActive,
                      message: l10n.medAdd,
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
              const SizedBox(height: 20),
              SectionHeader(title: l10n.medLogsTitle),
              const SizedBox(height: 8),
              logs.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(medicationLogsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return AppCard(
                      child: Text(
                        l10n.medNoLogs,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return AppCard(
                    child: Column(
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      items[i].medicationName ?? '',
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    Text(
                                      '${l10n.medTakenAt}: ${formatDateTime(items[i].takenAt ?? items[i].scheduledTime)}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                l10n.medicationLogStatusName(items[i].status),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (i != items.length - 1) const Divider(height: 20),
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
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.medication_rounded,
                  color: theme.colorScheme.primary,
                ),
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
                            medication.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            l10n.medicationActiveLabel(medication),
                            style: theme.textTheme.labelSmall,
                          ),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: medication.active
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${medication.dosage} • ${medication.frequency}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (medication.instructions != null &&
                        medication.instructions!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        medication.instructions!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    if (medication.startDate != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${l10n.medStartDate}: ${medication.startDate}'
                        '${medication.endDate != null ? ' • ${l10n.medEndDate}: ${medication.endDate}' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.commonDelete,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ),
          if (onTaken != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: logging ? null : onTaken,
              icon: logging
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(l10n.medLogTaken),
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
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.medAdd,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: l10n.medName),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.medNameRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _dosageController,
                decoration: InputDecoration(labelText: l10n.medDosage),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.medDosageRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _frequencyController,
                decoration: InputDecoration(labelText: l10n.medFrequency),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.medFrequencyRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _instructionsController,
                maxLines: 2,
                maxLength: 500,
                decoration: InputDecoration(labelText: l10n.medInstructions),
              ),
              const SizedBox(height: 6),
              AppCard(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.event_available_outlined),
                      title: Text(l10n.medStartDate),
                      subtitle: Text(formatDate(_startDate)),
                      trailing: TextButton(
                        onPressed: _saving ? null : _pickStart,
                        child: Text(l10n.apptChangeDateTime),
                      ),
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.event_busy_outlined),
                      title: Text(l10n.medEndDate),
                      subtitle: Text(
                        _endDate == null
                            ? l10n.commonOptional
                            : formatDate(_endDate!),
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
                const SizedBox(height: 10),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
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
