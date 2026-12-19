import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/providers.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../../profile/data/profile_repository.dart';

class AppSettings {
  const AppSettings({required this.locale, required this.themeMode});

  final Locale locale;
  final ThemeMode themeMode;

  AppSettings copyWith({Locale? locale, ThemeMode? themeMode}) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

class SettingsController extends Notifier<AppSettings> {
  static const languageKey = 'app_language';
  static const themeModeKey = 'app_theme_mode';

  SharedPreferences get _preferences => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    final savedLanguage = preferences.getString(languageKey);
    final language = savedLanguage == 'km' || savedLanguage == 'en'
        ? savedLanguage!
        : 'km';
    final savedTheme = preferences.getString(themeModeKey);
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == savedTheme,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(locale: Locale(language), themeMode: themeMode);
  }

  Future<void> setLanguage(String languageCode) async {
    if (languageCode != 'en' && languageCode != 'km') return;
    if (state.locale.languageCode == languageCode) return;
    await _preferences.setString(languageKey, languageCode);
    if (!ref.mounted) return;
    state = state.copyWith(locale: Locale(languageCode));

    final auth = ref.read(authControllerProvider);
    final user = auth.user;
    if (!auth.isAuthenticated || user == null) return;
    unawaited(_syncProfileLanguage(user, languageCode));
  }

  Future<void> _syncProfileLanguage(AppUser user, String languageCode) async {
    try {
      final updated = await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            current: user.copyWith(preferredLanguage: languageCode),
            fullName: user.fullName,
            preferredLanguage: languageCode,
            dateOfBirth: user.dateOfBirth,
            gender: user.gender,
            heightCm: user.heightCm,
            weightKg: user.weightKg,
          );
      if (!ref.mounted) return;
      await ref.read(authControllerProvider.notifier).applyUpdatedUser(updated);
    } catch (_) {
      // The local language preference remains effective when sync is offline.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _preferences.setString(themeModeKey, mode.name);
    if (!ref.mounted) return;
    state = state.copyWith(themeMode: mode);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
