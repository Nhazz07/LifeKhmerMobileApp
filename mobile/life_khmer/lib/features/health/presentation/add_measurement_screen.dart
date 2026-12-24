import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/health_repository.dart';
import '../domain/health_measurement.dart';

class AddMeasurementScreen extends ConsumerStatefulWidget {
  const AddMeasurementScreen({super.key, this.familyMemberId});

  final String? familyMemberId;

  @override
  ConsumerState<AddMeasurementScreen> createState() =>
      _AddMeasurementScreenState();
}

class _AddMeasurementScreenState extends ConsumerState<AddMeasurementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _valueController = TextEditingController();
  final _secondaryController = TextEditingController();
  final _notesController = TextEditingController();
  MeasurementType _type = MeasurementType.weight;
  DateTime _recordedAt = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _valueController.dispose();
    _secondaryController.dispose();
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
    final value = double.parse(
      _valueController.text.trim().replaceAll(',', '.'),
    );
    final secondary = _type.needsSecondary
        ? double.parse(_secondaryController.text.trim().replaceAll(',', '.'))
        : null;
    try {
      await ref
          .read(healthRepositoryProvider)
          .create(
            type: _type,
            value: value,
            secondaryValue: secondary,
            recordedAt: _recordedAt,
            notes: _notesController.text,
            familyMemberId: widget.familyMemberId,
          );
      ref.invalidate(healthMeasurementsProvider);
      if (widget.familyMemberId != null) {
        ref.invalidate(familyMemberMeasurementsProvider(widget.familyMemberId!));
      }
      ref.invalidate(dashboardSummaryProvider);
      if (!mounted) return;
      showAppSnackBar(context, context.l10n.healthSaveSuccess);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(
          widget.familyMemberId == null
              ? '/health'
              : '/family/${widget.familyMemberId}',
        );
      }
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
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(
          fallbackLocation: widget.familyMemberId == null
              ? '/health'
              : '/family/${widget.familyMemberId}',
        ),
        title: Text(l10n.healthAddMeasurement),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.familyMemberId != null) ...[
                  AppNotice(
                    icon: Icons.family_restroom_rounded,
                    message: l10n.familyRecordingForMember,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 16),
                ],
                DropdownButtonFormField<MeasurementType>(
                  initialValue: _type,
                  decoration: InputDecoration(
                    labelText: l10n.healthMeasurementType,
                    prefixIcon: const Icon(Icons.monitor_heart_outlined),
                  ),
                  items: MeasurementType.values
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(l10n.measurementTypeName(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _type = value;
                      _valueController.clear();
                      _secondaryController.clear();
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _valueController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: _type == MeasurementType.bloodPressure
                        ? l10n.healthSystolic
                        : l10n.healthValue,
                    prefixIcon: const Icon(Icons.straighten_rounded),
                    suffixText: _type.defaultUnit,
                  ),
                  validator: (value) {
                    final number = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );
                    if (number == null || number <= 0 || number > 1000) {
                      return l10n.healthValueRequired;
                    }
                    return null;
                  },
                ),
                if (_type.needsSecondary) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _secondaryController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.healthDiastolic,
                      prefixIcon: const Icon(Icons.favorite_border_rounded),
                      suffixText: _type.defaultUnit,
                    ),
                    validator: (value) {
                      final number = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      if (number == null || number <= 0 || number > 1000) {
                        return l10n.healthSecondaryValueRequired;
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  key: ValueKey(_type),
                  initialValue: _type.defaultUnit,
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: l10n.healthUnit,
                    prefixIcon: const Icon(Icons.info_outline_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const AppIconBadge(
                        icon: Icons.schedule_rounded,
                        color: AppColors.blue,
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
                              l10n.healthSelectDate,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatDateTime(_recordedAt),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _saving ? null : _pickDateTime,
                        child: Text(l10n.apptChangeDateTime),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: l10n.healthNotes,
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
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(l10n.healthSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
