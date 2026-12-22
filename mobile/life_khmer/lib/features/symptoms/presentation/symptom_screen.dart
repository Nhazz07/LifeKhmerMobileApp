import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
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
              const SizedBox(height: 22),
              SectionHeader(title: l10n.symptomHistorySubtitle),
              const SizedBox(height: 10),
              symptoms.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(symptomsProvider),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: EmptyState(
                        icon: Icons.healing_outlined,
                        title: l10n.symptomNoRecords,
                        message: l10n.symptomLog,
                      ),
                    );
                  }
                  return Column(
                    children: items
                        .map(
                          (record) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _SymptomCard(
                              record: record,
                              severityLabel: _severityLabel(
                                l10n,
                                record.severity,
                              ),
                              onDelete: () => _deleteSymptom(record),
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

class _SymptomCard extends StatelessWidget {
  const _SymptomCard({
    required this.record,
    required this.severityLabel,
    required this.onDelete,
  });

  final SymptomRecord record;
  final String severityLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = _severityColor(record.severity, scheme);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: Icons.healing_rounded,
            color: color,
            size: 42,
            iconSize: 21,
            radius: 13,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.symptomName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 8,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${l10n.symptomSeverity}: ${record.severity}/10 • $severityLabel',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${l10n.symptomLoggedAt}: ${formatDateTime(record.recordedAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (record.notes != null &&
                    record.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    record.notes!,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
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
    );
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
    final scheme = theme.colorScheme;
    final severityLabel = _severity <= 3
        ? l10n.symptomSeverityMild
        : _severity <= 6
        ? l10n.symptomSeverityModerate
        : l10n.symptomSeveritySevere;
    final severityColor = _severityColor(_severity, scheme);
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
              AppSheetHeader(title: l10n.symptomLog),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: l10n.symptomName,
                  prefixIcon: const Icon(Icons.healing_outlined),
                ),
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
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: severityColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$_severity / 10 • $severityLabel',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: severityColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: severityColor,
                  thumbColor: severityColor,
                  overlayColor: severityColor.withValues(alpha: 0.12),
                  inactiveTrackColor: severityColor.withValues(alpha: 0.18),
                ),
                child: Slider(
                  value: _severity.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: severityLabel,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _severity = value.round()),
                ),
              ),
              const SizedBox(height: 6),
              AppCard(
                padding: const EdgeInsets.all(6),
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  leading: AppIconBadge(
                    icon: Icons.schedule_rounded,
                    color: scheme.primary,
                    size: 36,
                    iconSize: 18,
                    radius: 11,
                  ),
                  title: Text(l10n.symptomRecordedAt),
                  subtitle: Text(
                    formatDateTime(_recordedAt),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
                decoration: InputDecoration(
                  labelText: l10n.symptomNotes,
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                AppNotice(
                  icon: Icons.error_outline_rounded,
                  message: _error!,
                  color: scheme.error,
                ),
              ],
              const SizedBox(height: 14),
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

Color _severityColor(int severity, ColorScheme scheme) {
  if (severity <= 3) return scheme.primary;
  if (severity <= 6) return AppColors.amber;
  return scheme.error;
}
