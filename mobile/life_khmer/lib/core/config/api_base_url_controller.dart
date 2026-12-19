import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/providers.dart';
import 'app_config.dart';

class ApiBaseUrlController extends Notifier<String> {
  static const storageKey = 'api_base_url';

  SharedPreferences get _preferences => ref.read(sharedPreferencesProvider);

  @override
  String build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    final stored = AppConfig.normalizeApiBaseUrl(
      preferences.getString(storageKey),
    );
    return stored ?? AppConfig.defaultApiBaseUrl;
  }

  Future<bool> setBaseUrl(String value) async {
    final normalized = AppConfig.normalizeApiBaseUrl(value);
    if (normalized == null) return false;
    await _preferences.setString(storageKey, normalized);
    if (!ref.mounted) return true;
    state = normalized;
    return true;
  }

  Future<void> resetToDefault() async {
    await _preferences.remove(storageKey);
    if (!ref.mounted) return;
    state = AppConfig.defaultApiBaseUrl;
  }
}

final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlController, String>(
  ApiBaseUrlController.new,
);
