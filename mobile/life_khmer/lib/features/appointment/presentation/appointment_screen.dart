import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/appointment_repository.dart';
import '../domain/appointment_models.dart';

class AppointmentScreen extends ConsumerStatefulWidget {
  const AppointmentScreen({super.key});

  @override
  ConsumerState<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends ConsumerState<AppointmentScreen> {
  int _tab = 0;

  Future<void> _openAddSheet() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddAppointmentSheet(),
    );
    if (created == true && mounted) {
      showAppSnackBar(context, context.l10n.apptCreateSuccess);
    }
  }

  Future<void> _cancelAppointment(Appointment appointment) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.apptCancelTitle),
        content: Text(l10n.apptCancelConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.apptCancel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(appointmentRepositoryProvider).cancel(appointment.id);
      ref.invalidate(appointmentsProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) showAppSnackBar(context, l10n.apptCancelSuccess);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, l10n.messageFor(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appointments = ref.watch(appointmentsProvider);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallbackLocation: '/'),
        title: Text(l10n.apptTitle),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  FilledButton.icon(
                    onPressed: _openAddSheet,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.apptSchedule),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text(l10n.apptUpcomingTab),
                        icon: const Icon(Icons.event_available_outlined),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text(l10n.apptPastTab),
                        icon: const Icon(Icons.history_rounded),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (selection) {
                      setState(() => _tab = selection.first);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: appointments.when(
                loading: () => LoadingView(message: l10n.commonLoading),
                error: (error, _) => ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(appointmentsProvider),
                ),
                data: (items) {
                  final upcoming =
                      items
                          .where(
                            (item) =>
                                !item.isCancelled &&
                                !item.isCompleted &&
                                item.appointmentTime.isAfter(now),
                          )
                          .toList()
                        ..sort(
                          (a, b) =>
                              a.appointmentTime.compareTo(b.appointmentTime),
                        );
                  final past =
                      items
                          .where(
                            (item) =>
                                item.isCancelled ||
                                item.isCompleted ||
                                !item.appointmentTime.isAfter(now),
                          )
                          .toList()
                        ..sort(
                          (a, b) =>
                              b.appointmentTime.compareTo(a.appointmentTime),
                        );
                  final shown = _tab == 0 ? upcoming : past;
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(appointmentsProvider);
                      await ref.read(appointmentsProvider.future);
                    },
                    child: shown.isEmpty
                        ? ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              EmptyState(
                                icon: Icons.event_busy_outlined,
                                title: _tab == 0
                                    ? l10n.apptNoUpcoming
                                    : l10n.apptNoPast,
                                message: l10n.apptSchedule,
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            itemCount: shown.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final appointment = shown[index];
                              return _AppointmentCard(
                                appointment: appointment,
                                onCancel:
                                    _tab == 0 &&
                                        appointment.status.toUpperCase() ==
                                            'SCHEDULED'
                                    ? () => _cancelAppointment(appointment)
                                    : null,
                              );
                            },
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.appointment, required this.onCancel});

  final Appointment appointment;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = appointment.status.toUpperCase();
    final isUpcoming = status == 'SCHEDULED';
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
                  Icons.event_available_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.doctorName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.healthcareFacility,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Chip(
                label: Text(
                  l10n.appointmentStatusName(appointment.status),
                  style: theme.textTheme.labelSmall,
                ),
                visualDensity: VisualDensity.compact,
                backgroundColor: isUpcoming
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHighest,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _InfoRow(
            icon: Icons.schedule_rounded,
            text: formatDateTime(appointment.appointmentTime),
          ),
          const SizedBox(height: 6),
          _InfoRow(icon: Icons.assignment_outlined, text: appointment.purpose),
          if (appointment.notes != null &&
              appointment.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            _InfoRow(icon: Icons.notes_rounded, text: appointment.notes!),
          ],
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.notifications_active_outlined,
            text:
                '${l10n.apptReminderLabel}: ${appointment.reminderMinutesBefore}',
          ),
          if (onCancel != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onCancel,
              icon: const Icon(Icons.cancel_outlined),
              label: Text(l10n.apptCancel),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}

class _AddAppointmentSheet extends ConsumerStatefulWidget {
  const _AddAppointmentSheet();

  @override
  ConsumerState<_AddAppointmentSheet> createState() =>
      _AddAppointmentSheetState();
}

class _AddAppointmentSheetState extends ConsumerState<_AddAppointmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _doctorController = TextEditingController();
  final _facilityController = TextEditingController();
  final _purposeController = TextEditingController();
  final _notesController = TextEditingController();
  final _reminderController = TextEditingController(text: '30');
  DateTime _appointmentTime = DateTime.now().add(const Duration(hours: 1));
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _doctorController.dispose();
    _facilityController.dispose();
    _purposeController.dispose();
    _notesController.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final initial = _appointmentTime.isAfter(now)
        ? _appointmentTime
        : now.add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _appointmentTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _error = null;
    });
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    if (!_appointmentTime.isAfter(DateTime.now())) {
      setState(() => _error = l10n.apptTimeFuture);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final reminder = int.tryParse(_reminderController.text.trim()) ?? 30;
    try {
      await ref
          .read(appointmentRepositoryProvider)
          .create(
            doctorName: _doctorController.text,
            healthcareFacility: _facilityController.text,
            appointmentTime: _appointmentTime,
            purpose: _purposeController.text,
            notes: _notesController.text,
            reminderMinutesBefore: reminder < 0 ? 0 : reminder,
          );
      ref.invalidate(appointmentsProvider);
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
                l10n.apptSchedule,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _doctorController,
                decoration: InputDecoration(labelText: l10n.apptDoctor),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.apptDoctorRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _facilityController,
                decoration: InputDecoration(labelText: l10n.apptFacility),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.apptFacilityRequired
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _purposeController,
                decoration: InputDecoration(labelText: l10n.apptPurpose),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.apptPurposeRequired
                    : null,
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(10),
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(l10n.apptTime),
                  subtitle: Text(formatDateTime(_appointmentTime)),
                  trailing: TextButton(
                    onPressed: _saving ? null : _pickDateTime,
                    child: Text(l10n.apptSelectDateTime),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _reminderController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.apptReminderLabel,
                  prefixIcon: const Icon(Icons.notifications_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                maxLength: 1000,
                decoration: InputDecoration(labelText: l10n.apptNotes),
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
                    : Text(l10n.apptSchedule),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
