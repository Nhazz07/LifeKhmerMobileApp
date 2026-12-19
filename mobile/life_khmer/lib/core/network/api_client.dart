import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/api_base_url_controller.dart';
import '../config/app_config.dart';
import '../storage/providers.dart';
import '../storage/token_storage.dart';
import 'api_failure.dart';

class ApiClient {
  ApiClient(
    this._tokenStorage, {
    String? baseUrl,
    Dio? client,
  }) : dio =
           client ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl ?? AppConfig.defaultApiBaseUrl,
               connectTimeout: const Duration(seconds: 12),
               sendTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(seconds: 45),
               headers: const {'Accept': 'application/json'},
             ),
           ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['skipAuth'] != true) {
            final token = await _tokenStorage.readAccessToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          final isUnauthorized = error.response?.statusCode == 401;
          final isAuthPath = _authPaths.any(request.path.contains);
          final alreadyRetried = request.extra['retried'] == true;

          if (!isUnauthorized || isAuthPath || alreadyRetried) {
            handler.next(error);
            return;
          }

          final refreshed = await _refreshTokens();
          if (!refreshed) {
            await onSessionExpired?.call();
            handler.next(error);
            return;
          }

          try {
            final access = await _tokenStorage.readAccessToken();
            request.headers['Authorization'] = 'Bearer $access';
            request.extra = {...request.extra, 'retried': true};
            final response = await dio.fetch<dynamic>(request);
            handler.resolve(response);
          } catch (retryError) {
            handler.next(retryError is DioException ? retryError : error);
          }
        },
      ),
    );
  }

  static const _authPaths = [
    'auth/login',
    'auth/register',
    'auth/refresh',
    'auth/logout',
    'auth/logout-all',
    'auth/forgot-password',
    'auth/reset-password',
  ];

  final TokenStorage _tokenStorage;
  final Dio dio;
  Future<void> Function()? onSessionExpired;
  Future<bool>? _refreshInFlight;

  Future<bool> _refreshTokens() async {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final future = _performRefresh();
    _refreshInFlight = future;
    try {
      return await future;
    } finally {
      _refreshInFlight = null;
    }
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;

    try {
      final response = await dio.post<dynamic>(
        'auth/refresh',
        data: {'refreshToken': refreshToken},
        options: Options(extra: {'skipAuth': true}),
      );
      final body = response.data;
      final data = body is Map ? body['data'] : null;
      if (data is! Map) return false;
      final access = data['accessToken'];
      final refresh = data['refreshToken'];
      if (access is! String || refresh is! String) return false;
      await _tokenStorage.saveTokens(
        accessToken: access,
        refreshToken: refresh,
      );
      return true;
    } on DioException {
      return false;
    }
  }

  void updateBaseUrl(String baseUrl) {
    final normalized = AppConfig.normalizeApiBaseUrl(baseUrl);
    if (normalized != null) {
      dio.options.baseUrl = normalized;
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await dio.get<dynamic>(path, queryParameters: query);
      return _unwrap(response);
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  Future<dynamic> post(String path, [Object? data]) async {
    try {
      final response = await dio.post<dynamic>(path, data: data);
      return _unwrap(response);
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  Future<dynamic> put(String path, [Object? data]) async {
    try {
      final response = await dio.put<dynamic>(path, data: data);
      return _unwrap(response);
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  Future<dynamic> patch(String path, [Object? data]) async {
    try {
      final response = await dio.patch<dynamic>(path, data: data);
      return _unwrap(response);
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  Future<void> delete(String path) async {
    try {
      await dio.delete<dynamic>(path);
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  Future<dynamic> postMultipart(String path, FormData formData) async {
    try {
      final response = await dio.post<dynamic>(
        path,
        data: formData,
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return _unwrap(response);
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }

  dynamic _unwrap(Response<dynamic> response) {
    final body = response.data;
    if (body is Map) {
      if (body['success'] == false) {
        throw ApiFailure(
          kind: ApiFailureKind.unknown,
          statusCode: response.statusCode,
          detail: body['message'] is String ? body['message'] as String : null,
        );
      }
      if (body.containsKey('data')) return body['data'];
    }
    return body;
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    ref.watch(tokenStorageProvider),
    baseUrl: ref.read(apiBaseUrlProvider),
  );
  ref.listen<String>(apiBaseUrlProvider, (_, next) {
    client.updateBaseUrl(next);
  });
  ref.onDispose(() {
    client.dio.close(force: true);
  });
  return client;
});
