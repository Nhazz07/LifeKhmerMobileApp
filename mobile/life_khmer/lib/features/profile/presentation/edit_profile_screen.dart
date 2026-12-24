import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../settings/presentation/settings_controller.dart';
import '../data/profile_repository.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _genderController;
  late final TextEditingController _heightController;
  late final TextEditingController _weightController;
  late final TextEditingController _sugarLimitController;
  DateTime? _dateOfBirth;
  String _preferredLanguage = 'km';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _fullNameController = TextEditingController(text: user?.fullName ?? '');
    _genderController = TextEditingController(text: user?.gender ?? '');
    _heightController = TextEditingController(
      text: user?.heightCm == null ? '' : _trimNumber(user!.heightCm!),
    );
    _weightController = TextEditingController(
      text: user?.weightKg == null ? '' : _trimNumber(user!.weightKg!),
    );
    _sugarLimitController = TextEditingController(
      text: _trimNumber(user?.dailySugarLimitG ?? 30),
    );
    _dateOfBirth = user?.dateOfBirth == null
        ? null
        : DateTime.tryParse(user!.dateOfBirth!);
    final preference = user?.preferredLanguage;
    _preferredLanguage = preference == 'km' || preference == 'en'
        ? preference!
        : 'km';
  }

  String _trimNumber(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _genderController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _sugarLimitController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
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
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final heightText = _heightController.text.trim();
    final weightText = _weightController.text.trim();
    final height = heightText.isEmpty
        ? null
        : double.parse(heightText.replaceAll(',', '.'));
    final weight = weightText.isEmpty
        ? null
        : double.parse(weightText.replaceAll(',', '.'));
    final sugarLimit = double.parse(
      _sugarLimitController.text.trim().replaceAll(',', '.'),
    );
    try {
      final updated = await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            current: user,
            fullName: _fullNameController.text,
            preferredLanguage: _preferredLanguage,
            dateOfBirth: _dateOfBirth == null
                ? null
                : formatApiDate(_dateOfBirth!),
            gender: _genderController.text,
            heightCm: height,
            weightKg: weight,
            dailySugarLimitG: sugarLimit,
          );
      await ref.read(authControllerProvider.notifier).applyUpdatedUser(updated);
      final currentLocale = ref.read(settingsProvider).locale.languageCode;
      if (currentLocale != _preferredLanguage) {
        await ref
            .read(settingsProvider.notifier)
            .setLanguage(_preferredLanguage);
      }
      ref.invalidate(profileProvider);
      if (!mounted) return;
      showAppSnackBar(context, context.l10n.profileSaveSuccess);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile');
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
        leading: const AppBackButton(fallbackLocation: '/profile'),
        title: Text(l10n.profileEditTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _fullNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.authFullName,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? l10n.authFullNameRequired
                      : null,
                ),
                const SizedBox(height: 16),
                AppCard(
                  padding: const EdgeInsets.all(6),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: AppIconBadge(
                      icon: Icons.cake_outlined,
                      color: scheme.primary,
                      size: 36,
                      iconSize: 18,
                      radius: 11,
                    ),
                    title: Text(l10n.authDateOfBirth),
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
                                : () => setState(() => _dateOfBirth = null),
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _genderController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: l10n.profileGenderOptional,
                    prefixIcon: const Icon(Icons.wc_outlined),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _heightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.profileHeight,
                          prefixIcon: const Icon(Icons.height_rounded),
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (text.isEmpty) return null;
                          final number = double.tryParse(
                            text.replaceAll(',', '.'),
                          );
                          if (number == null || number < 30 || number > 300) {
                            return l10n.profileInvalidHeight;
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.profileWeight,
                          prefixIcon: const Icon(Icons.monitor_weight_outlined),
                        ),
                        validator: (value) {
                          final text = (value ?? '').trim();
                          if (text.isEmpty) return null;
                          final number = double.tryParse(
                            text.replaceAll(',', '.'),
                          );
                          if (number == null || number < 2 || number > 500) {
                            return l10n.profileInvalidWeight;
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _sugarLimitController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.profileDailySugarLimit,
                    prefixIcon: const Icon(Icons.cake_outlined),
                  ),
                  validator: (value) {
                    final number = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );
                    if (number == null || number <= 0 || number > 2000) {
                      return l10n.profileInvalidSugarLimit;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _preferredLanguage,
                  decoration: InputDecoration(
                    labelText: l10n.profilePreferredLanguage,
                    prefixIcon: const Icon(Icons.language_rounded),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'en',
                      child: Text(l10n.settingsLanguageEn),
                    ),
                    DropdownMenuItem(
                      value: 'km',
                      child: Text(l10n.settingsLanguageKm),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _preferredLanguage = value);
                          }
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
