import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_khmer/core/network/api_client.dart';
import 'package:life_khmer/core/network/api_failure.dart';
import 'package:life_khmer/core/storage/token_storage.dart';

import 'test_support.dart';

void main() {
  late MemoryTokenStorage storage;
  late FakeAdapter adapter;
  late Dio dio;

  ApiClient createClient() {
    dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1/'));
    dio.httpClientAdapter = adapter;
    return ApiClient(storage, client: dio);
  }

  setUp(() {
    storage = MemoryTokenStorage();
  });

  tearDown(() {
    dio.close(force: true);
  });

  test('attaches the access token and unwraps ApiResponse data', () async {
    await storage.saveTokens(accessToken: 'abc-token', refreshToken: 'r1');
    String? authorization;
    adapter = FakeAdapter((options) {
      authorization = options.headers['Authorization'] as String?;
      return apiOk({'value': 42});
    });
    final client = createClient();

    final data = await client.get('auth/me');

    expect(authorization, 'Bearer abc-token');
    expect(data, {'value': 42});
  });

  test('refreshes once on 401, persists rotated tokens and retries', () async {
    await storage.saveTokens(
      accessToken: 'old-access',
      refreshToken: 'old-refresh',
    );
    final meHeaders = <Object?>[];
    final refreshBodies = <Object?>[];
    var meCalls = 0;
    adapter = FakeAdapter((options) {
      final path = options.uri.path;
      if (path.endsWith('/auth/refresh')) {
        refreshBodies.add(options.data);
        expect(options.extra['skipAuth'], isTrue);
        expect(options.headers['Authorization'], isNull);
        return apiOk({
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
        });
      }
      if (path.endsWith('/auth/me')) {
        meCalls++;
        meHeaders.add(options.headers['Authorization']);
        if (meCalls == 1) return apiError('expired', status: 401);
        return apiOk({'userId': 'u1'});
      }
      return apiError('unexpected', status: 500);
    });
    final client = createClient();

    final data = await client.get('auth/me');

    expect(data, {'userId': 'u1'});
    expect(meCalls, 2);
    expect(meHeaders, ['Bearer old-access', 'Bearer new-access']);
    expect(refreshBodies, [
      {'refreshToken': 'old-refresh'},
    ]);
    expect(await storage.readAccessToken(), 'new-access');
    expect(await storage.readRefreshToken(), 'new-refresh');
  });

  test(
    'notifies session expiry and surfaces unauthorized when refresh fails',
    () async {
      await storage.saveTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
      );
      var refreshCalls = 0;
      var expiredCalls = 0;
      adapter = FakeAdapter((options) {
        final path = options.uri.path;
        if (path.endsWith('/auth/refresh')) {
          refreshCalls++;
          return apiError('refresh expired', status: 401);
        }
        return apiError('expired', status: 401);
      });
      final client = createClient();
      client.onSessionExpired = () async => expiredCalls++;

      await expectLater(
        client.get('nutrition/meals'),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.kind,
            'kind',
            ApiFailureKind.unauthorized,
          ),
        ),
      );
      expect(refreshCalls, 1);
      expect(expiredCalls, 1);
    },
  );

  test(
    'does not refresh credentials when an auth endpoint returns 401',
    () async {
      await storage.saveTokens(accessToken: 'access', refreshToken: 'refresh');
      var refreshCalls = 0;
      adapter = FakeAdapter((options) {
        if (options.uri.path.endsWith('/auth/refresh')) {
          refreshCalls++;
          return apiOk({'accessToken': 'x', 'refreshToken': 'y'});
        }
        return apiError('Bad credentials', status: 401);
      });
      final client = createClient();

      await expectLater(
        client.post('auth/login', {'email': 'a@b.com', 'password': 'bad'}),
        throwsA(
          isA<ApiFailure>().having(
            (failure) => failure.kind,
            'kind',
            ApiFailureKind.unauthorized,
          ),
        ),
      );
      expect(refreshCalls, 0);
    },
  );

  test('rejects success=false envelopes and maps server failures', () async {
    var call = 0;
    adapter = FakeAdapter((options) {
      call++;
      if (call == 1) {
        return jsonResponse({'success': false, 'message': 'Validation failed'});
      }
      return apiError('Down', status: 503);
    });
    final client = createClient();

    await expectLater(
      client.get('health/measurements'),
      throwsA(
        isA<ApiFailure>()
            .having((f) => f.kind, 'kind', ApiFailureKind.unknown)
            .having((f) => f.detail, 'detail', 'Validation failed'),
      ),
    );
    await expectLater(
      client.get('health/measurements'),
      throwsA(
        isA<ApiFailure>().having(
          (f) => f.kind,
          'kind',
          ApiFailureKind.unavailable,
        ),
      ),
    );
  });
}
