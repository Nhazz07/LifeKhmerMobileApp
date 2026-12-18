import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef FakeHandler = ResponseBody Function(RequestOptions options);

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final FakeHandler handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Object? body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody apiOk(Object? data, {int status = 200}) {
  return jsonResponse({
    'success': true,
    'message': 'ok',
    'data': data,
  }, status: status);
}

ResponseBody apiError(String message, {int status = 400}) {
  return jsonResponse({
    'success': false,
    'message': message,
    'data': null,
  }, status: status);
}

ResponseBody noContent() => ResponseBody.fromString('', 204);

Map<String, dynamic> healthTipJson() => {
  'id': 'tip-1',
  'title': 'Drink water',
  'titleKm': 'ញ៉ាំទឹក',
  'description': 'Stay hydrated throughout the day.',
  'descriptionKm': 'ផឹកទឹកឱ្យបានគ្រប់គ្រាន់ពេញមួយថ្ងៃ។',
  'category': 'HYDRATION',
};

Map<String, dynamic> userJson() => {
  'userId': '11111111-1111-1111-1111-111111111111',
  'accountId': '22222222-2222-2222-2222-222222222222',
  'fullName': 'Sokha Test',
  'email': 'sokha@example.com',
  'dateOfBirth': '1995-05-12',
  'gender': 'FEMALE',
  'heightCm': 165.5,
  'weightKg': 58.2,
  'preferredLanguage': 'en',
  'profileImageKey': null,
  'status': 'ACTIVE',
  'createdAt': '2026-01-01T08:00:00',
  'updatedAt': '2026-01-02T08:00:00',
};

Map<String, dynamic> loginJson() => {
  'userId': '11111111-1111-1111-1111-111111111111',
  'accountId': '22222222-2222-2222-2222-222222222222',
  'fullName': 'Sokha Test',
  'email': 'sokha@example.com',
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
  'tokenType': 'Bearer',
  'expiresIn': 3600,
  'createdAt': '2026-01-01T08:00:00',
  'updatedAt': '2026-01-01T08:00:00',
};

Map<String, dynamic> emptyPage() => {
  'content': <Object?>[],
  'number': 0,
  'size': 100,
  'totalElements': 0,
  'totalPages': 0,
  'last': true,
};
