import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../data/family_repository.dart';

class FamilyMemberFormScreen extends ConsumerStatefulWidget {
  const FamilyMemberFormScreen({super.key, this.memberId});

  final String? memberId;

  @override
  ConsumerState<FamilyMemberFormScreen> createState() =>
      _FamilyMemberFormScreenState();
}

class _FamilyMemberFormScreenState
    extends ConsumerState<FamilyMemberFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _relationshipController = TextEditingController();
  final _genderController = TextEditingController();
  final _sugarLimitController = TextEditingController(text: '30');

  DateTime? _dateOfBirth;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.memberId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final member = await ref
          .read(familyRepositoryProvider)
          .get(widget.memberId!);
      if (!mounted) return;
      _nameController.text = member.fullName;
      _relationshipController.text = member.relationship;
      _genderController.text = member.gender ?? '';
      _sugarLimitController.text = member.dailySugarLimitG.toStringAsFixed(0);
      _dateOfBirth = member.dateOfBirth == null
          ? null
          : DateTime.tryParse(member.dateOfBirth!);
      setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.messageFor(error);
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationshipController.dispose();
    _genderController.dispose();
    _sugarLimitController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 10, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _dateOfBirth = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final sugarLimit = double.parse(
        _sugarLimitController.text.trim().replaceAll(',', '.'),
      );
      final repo = ref.read(familyRepositoryProvider);
      if (_isEdit) {
        await repo.update(
          id: widget.memberId!,
          fullName: _nameController.text,
          relationship: _relationshipController.text,
          dateOfBirth: _dateOfBirth == null
              ? null
              : formatApiDate(_dateOfBirth!),
          gender: _genderController.text,
          dailySugarLimitG: sugarLimit,
        );
      } else {
        await repo.create(
          fullName: _nameController.text,
          relationship: _relationshipController.text,
          dateOfBirth: _dateOfBirth == null
              ? null
              : formatApiDate(_dateOfBirth!),
          gender: _genderController.text,
          dailySugarLimitG: sugarLimit,
        );
      }
      ref.invalidate(familyMembersProvider);
      if (_isEdit) ref.invalidate(familyMemberProvider(widget.memberId!));
      if (!mounted) return;
      showAppSnackBar(
        context,
        _isEdit ? l10n.familyUpdateSuccess : l10n.familySaveSuccess,
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/family');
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
    final fallback = _isEdit ? '/family/${widget.memberId}' : '/family';
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(fallbackLocation: fallback),
        title: Text(_isEdit ? l10n.familyEdit : l10n.familyAdd),
      ),
      body: SafeArea(
        child: _loading
            ? LoadingView(message: l10n.commonLoading)
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        enabled: !_saving,
                        maxLength: 100,
                        decoration: InputDecoration(
                          labelText: l10n.familyName,
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.familyNameRequired
                            : null,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _relationshipController,
                        enabled: !_saving,
                        maxLength: 50,
                        decoration: InputDecoration(
                          labelText: l10n.familyRelationship,
                          hintText: l10n.familyRelationshipHint,
                          prefixIcon: const Icon(Icons.family_restroom_rounded),
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? l10n.familyRelationshipRequired
                            : null,
                      ),
                      const SizedBox(height: 8),
                      AppCard(
                        padding: const EdgeInsets.all(6),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          leading: AppIconBadge(
                            icon: Icons.cake_outlined,
                            color: scheme.primary,
                            size: 36,
                            iconSize: 18,
                            radius: 11,
                          ),
                          title: Text(l10n.familyDobOptional),
                          subtitle: Text(
                            _dateOfBirth == null
                                ? l10n.profileNotSet
                                : formatDate(_dateOfBirth!),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: _dateOfBirth == null
                              ? TextButton(
                                  onPressed: _saving ? null : _pickDateOfBirth,
                                  child: Text(l10n.profileSelectDob),
                                )
                              : IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => setState(
                                          () => _dateOfBirth = null,
                                        ),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _genderController,
                        enabled: !_saving,
                        maxLength: 30,
                        decoration: InputDecoration(
                          labelText: l10n.familyGenderOptional,
                          prefixIcon: const Icon(Icons.wc_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _sugarLimitController,
                        enabled: !_saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.familySugarLimit,
                          prefixIcon: const Icon(Icons.cake_outlined),
                        ),
                        validator: (value) {
                          final number = double.tryParse(
                            (value ?? '').trim().replaceAll(',', '.'),
                          );
                          if (number == null || number <= 0 || number > 2000) {
                            return l10n.familySugarLimitInvalid;
                          }
                          return null;
                        },
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        AppNotice(
                          icon: Icons.error_outline_rounded,
                          message: _error!,
                          color: scheme.error,
                        ),
                      ],
                      const SizedBox(height: 20),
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
      ),
    );
  }
}
