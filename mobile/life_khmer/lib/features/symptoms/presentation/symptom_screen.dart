import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../localization/generated/app_localizations.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/symptom_repository.dart';
import '../domain/symptom_record.dart';

class SymptomScreen extends ConsumerStatefulWidget {
  const SymptomScreen({super.key});

  @override
  ConsumerState<SymptomScreen> createState() => _SymptomScreenState();
}

class _SymptomScreenState extends ConsumerState<SymptomScreen> {
  Future<void> _openAddSheet() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddSymptomSheet(),
    );
    if (created == true && mounted) {
      showAppSnackBar(context, context.l10n.symptomSaveSuccess);
    }
  }

  Future<void> _deleteSymptom(SymptomRecord record) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.symptomDeleteTitle),
        content: Text(l10n.symptomDeleteConfirm),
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
      await ref.read(symptomRepositoryProvider).delete(record.id);
      ref.invalidate(symptomsProvider);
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
    final symptoms = ref.watch(symptomsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(l10n.symptomTitle),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(symptomsProvider);
            await ref.read(symptomsProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              FilledButton.icon(
                onPressed: _openAddSheet,
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.symptomLog),
              ),
              const SizedBox(height: 20),
              SectionHeader(title: l10n.symptomHistorySubtitle),
              const SizedBox(height: 8),
              symptoms.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(symptomsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.healing_outlined,
                      title: l10n.symptomNoRecords,
                      message: l10n.symptomLog,
                    );
                  }
                  return Column(
                    children: items
                        .map(
                          (record) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AppCard(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.errorContainer
                                          .withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.healing_rounded,
                                      color: theme.colorScheme.onErrorContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          record.symptomName,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${l10n.symptomSeverity}: ${record.severity}/10 (${_severityLabel(l10n, record.severity)})',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme.colorScheme.error,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${l10n.symptomLoggedAt}: ${formatDateTime(record.recordedAt)}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                        if (record.notes != null &&
                                            record.notes!
                                                .trim()
                                                .isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            record.notes!,
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: l10n.commonDelete,
                                    onPressed: () => _deleteSymptom(record),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _severityLabel(AppLocalizations l10n, int severity) {
    if (severity <= 3) return l10n.symptomSeverityMild;
    if (severity <= 6) return l10n.symptomSeverityModerate;
    return l10n.symptomSeveritySevere;
  }
}

class _AddSymptomSheet extends ConsumerStatefulWidget {
  const _AddSymptomSheet();

  @override
  ConsumerState<_AddSymptomSheet> createState() => _AddSymptomSheetState();
}

class _AddSymptomSheetState extends ConsumerState<_AddSymptomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  int _severity = 3;
  DateTime _recordedAt = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _recordedAt.isAfter(now) ? now : _recordedAt,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_recordedAt),
    );
    if (time == null || !mounted) return;
    var selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (selected.isAfter(now)) selected = now;
    setState(() => _recordedAt = selected);
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(symptomRepositoryProvider)
          .create(
            symptomName: _nameController.text,
            severity: _severity,
            recordedAt: _recordedAt,
            notes: _notesController.text,
          );
      ref.invalidate(symptomsProvider);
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
    final severityLabel = _severity <= 3
        ? l10n.symptomSeverityMild
        : _severity <= 6
        ? l10n.symptomSeverityModerate
        : l10n.symptomSeveritySevere;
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
                l10n.symptomLog,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(labelText: l10n.symptomName),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.symptomNameRequired
                    : null,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.symptomSeverity,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Chip(
                    label: Text('$_severity / 10 • $severityLabel'),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              Slider(
                value: _severity.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: severityLabel,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _severity = value.round()),
              ),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.all(10),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(l10n.symptomRecordedAt),
                  subtitle: Text(formatDateTime(_recordedAt)),
                  trailing: TextButton(
                    onPressed: _saving ? null : _pickDateTime,
                    child: Text(l10n.symptomSelectDateTime),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                maxLength: 1000,
                decoration: InputDecoration(labelText: l10n.symptomNotes),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 12),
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
