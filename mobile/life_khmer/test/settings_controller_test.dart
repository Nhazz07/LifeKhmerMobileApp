import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_khmer/core/network/api_client.dart';
import 'package:life_khmer/core/storage/providers.dart';
import 'package:life_khmer/core/storage/token_storage.dart';
import 'package:life_khmer/features/settings/presentation/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'defaults to English/system and persists language and theme choices',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final storage = MemoryTokenStorage();
      final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1/'));
      final client = ApiClient(storage, client: dio);
      addTearDown(() {
        dio.close(force: true);
      });

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          tokenStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(settingsProvider).locale, const Locale('en'));
      expect(container.read(settingsProvider).themeMode, ThemeMode.system);

      await container.read(settingsProvider.notifier).setLanguage('km');
      expect(container.read(settingsProvider).locale, const Locale('km'));
      expect(preferences.getString(SettingsController.languageKey), 'km');

      await container.read(settingsProvider.notifier).setLanguage('fr');
      expect(container.read(settingsProvider).locale, const Locale('km'));

      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
      expect(preferences.getString(SettingsController.themeModeKey), 'dark');

      final reloaded = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          tokenStorageProvider.overrideWithValue(storage),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(reloaded.dispose);
      expect(reloaded.read(settingsProvider).locale, const Locale('km'));
      expect(reloaded.read(settingsProvider).themeMode, ThemeMode.dark);
    },
  );
}
