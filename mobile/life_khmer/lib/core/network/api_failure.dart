import 'package:dio/dio.dart';

enum ApiFailureKind {
  network,
  timeout,
  cancelled,
  unauthorized,
  forbidden,
  notFound,
  validation,
  conflict,
  rateLimited,
  unavailable,
  server,
  unknown,
}

class ApiFailure implements Exception {
  const ApiFailure({required this.kind, this.statusCode, this.detail});

  final ApiFailureKind kind;
  final int? statusCode;
  final String? detail;

  factory ApiFailure.from(Object error) {
    if (error is ApiFailure) return error;
    if (error is! DioException) {
      return ApiFailure(kind: ApiFailureKind.unknown, detail: error.toString());
    }

    final response = error.response;
    final status = response?.statusCode;
    final data = response?.data;
    String? detail;
    if (data is Map && data['message'] is String) {
      detail = data['message'] as String;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return ApiFailure(
          kind: ApiFailureKind.timeout,
          statusCode: status,
          detail: detail,
        );
      case DioExceptionType.cancel:
        return ApiFailure(
          kind: ApiFailureKind.cancelled,
          statusCode: status,
          detail: detail,
        );
      case DioExceptionType.connectionError:
        return ApiFailure(
          kind: ApiFailureKind.network,
          statusCode: status,
          detail: detail,
        );
      case DioExceptionType.badCertificate:
        return ApiFailure(
          kind: ApiFailureKind.network,
          statusCode: status,
          detail: detail,
        );
      case DioExceptionType.badResponse:
        return _fromStatus(status, detail);
      case DioExceptionType.unknown:
        if (status != null) return _fromStatus(status, detail);
        return ApiFailure(
          kind: ApiFailureKind.network,
          detail: detail ?? error.message,
        );
    }
  }

  static ApiFailure _fromStatus(int? status, String? detail) {
    final kind = switch (status) {
      400 || 422 || 413 => ApiFailureKind.validation,
      401 => ApiFailureKind.unauthorized,
      403 => ApiFailureKind.forbidden,
      404 => ApiFailureKind.notFound,
      409 => ApiFailureKind.conflict,
      429 => ApiFailureKind.rateLimited,
      503 => ApiFailureKind.unavailable,
      final code when code != null && code >= 500 => ApiFailureKind.server,
      _ => ApiFailureKind.unknown,
    };
    return ApiFailure(kind: kind, statusCode: status, detail: detail);
  }

  @override
  String toString() =>
      'ApiFailure($kind, status: $statusCode, detail: $detail)';
}
