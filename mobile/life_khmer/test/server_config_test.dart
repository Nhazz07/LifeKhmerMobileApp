import 'package:flutter_test/flutter_test.dart';
import 'package:life_khmer/core/config/api_base_url_controller.dart';
import 'package:life_khmer/core/config/app_config.dart';
import 'package:life_khmer/core/network/api_client.dart';
import 'package:life_khmer/core/storage/providers.dart';
import 'package:life_khmer/core/storage/token_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppConfig.normalizeApiBaseUrl', () {
    test('normalizes valid server addresses', () {
      expect(
        AppConfig.normalizeApiBaseUrl('http://192.168.1.10:8090'),
        'http://192.168.1.10:8090/api/v1/',
      );
      expect(
        AppConfig.normalizeApiBaseUrl('http://192.168.1.10:8090/'),
        'http://192.168.1.10:8090/api/v1/',
      );
      expect(
        AppConfig.normalizeApiBaseUrl('  http://localhost:8090/api/v1  '),
        'http://localhost:8090/api/v1/',
      );
      expect(
        AppConfig.normalizeApiBaseUrl('https://api.example.com/prefix/api/v1?x=1#y'),
        'https://api.example.com/prefix/api/v1/',
      );
    });

    test('rejects invalid server addresses', () {
      expect(AppConfig.normalizeApiBaseUrl(null), isNull);
      expect(AppConfig.normalizeApiBaseUrl(''), isNull);
      expect(AppConfig.normalizeApiBaseUrl('not a url'), isNull);
      expect(AppConfig.normalizeApiBaseUrl('ftp://example.com'), isNull);
      expect(AppConfig.normalizeApiBaseUrl('http://'), isNull);
    });
  });

  group('ApiBaseUrlController', () {
    test('persists server address and updates the API client base URL', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final storage = MemoryTokenStorage();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          tokenStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);

      final client = container.read(apiClientProvider);
      final controller = container.read(apiBaseUrlProvider.notifier);

      expect(
        await controller.setBaseUrl(' http://192.168.1.20:8090 '),
        isTrue,
      );
      expect(
        container.read(apiBaseUrlProvider),
        'http://192.168.1.20:8090/api/v1/',
      );
      expect(
        preferences.getString(ApiBaseUrlController.storageKey),
        'http://192.168.1.20:8090/api/v1/',
      );
      expect(client.dio.options.baseUrl, 'http://192.168.1.20:8090/api/v1/');

      expect(await controller.setBaseUrl('bad url'), isFalse);
      expect(
        container.read(apiBaseUrlProvider),
        'http://192.168.1.20:8090/api/v1/',
      );

      final reloaded = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          tokenStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(reloaded.dispose);
      expect(
        reloaded.read(apiBaseUrlProvider),
        'http://192.168.1.20:8090/api/v1/',
      );

      await controller.resetToDefault();
      expect(
        container.read(apiBaseUrlProvider),
        AppConfig.defaultApiBaseUrl,
      );
      expect(
        preferences.getString(ApiBaseUrlController.storageKey),
        isNull,
      );
    });
  });
}
