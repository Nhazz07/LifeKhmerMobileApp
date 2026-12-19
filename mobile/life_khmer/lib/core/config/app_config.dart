import 'package:flutter/foundation.dart';

class AppConfig {
  static const String _configuredApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );

  static String get defaultApiBaseUrl {
    if (_configuredApiBaseUrl.trim().isNotEmpty) {
      return normalizeApiBaseUrl(_configuredApiBaseUrl) ??
          _configuredApiBaseUrl.trim();
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8090/api/v1/';
    }
    return 'http://localhost:8090/api/v1/';
  }

  static String? normalizeApiBaseUrl(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    final rawPath = uri.path;
    final path = rawPath.isEmpty || rawPath == '/'
        ? '/api/v1/'
        : (rawPath.endsWith('/') ? rawPath : '$rawPath/');
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: path,
    ).toString();
  }
}
