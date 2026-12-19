import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_khmer/app/navigation/auth_gate_service.dart';
import 'package:life_khmer/app/router.dart';
import 'package:life_khmer/core/local/app_database.dart';
import 'package:life_khmer/core/network/api_client.dart';
import 'package:life_khmer/core/storage/providers.dart';
import 'package:life_khmer/core/storage/token_storage.dart';
import 'package:life_khmer/core/widgets/food_image.dart';
import 'package:life_khmer/features/authentication/presentation/auth_required_screen.dart';
import 'package:life_khmer/features/authentication/presentation/login_screen.dart';
import 'package:life_khmer/features/authentication/presentation/onboarding_screen.dart';
import 'package:life_khmer/features/dashboard/presentation/dashboard_screen.dart';
import 'package:life_khmer/features/medication/presentation/medication_screen.dart';
import 'package:life_khmer/localization/generated/app_localizations.dart';
import 'package:life_khmer/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

final _km = lookupAppLocalizations(const Locale('km'));

ResponseBody baseHandler(RequestOptions options) {
  final path = options.uri.path;
  if (path.endsWith('/dashboard/guest-info')) {
    return apiOk({
      'appName': 'LifeKhmer',
      'tagline': 'Healthy living, every day.',
      'features': ['Calorie diary', 'Health tracking'],
      'callToAction': 'Sign in to start',
    });
  }
  if (path.endsWith('/public/health-tips')) {
    return apiOk([healthTipJson()]);
  }
  if (path.endsWith('/auth/login')) {
    return apiOk(loginJson());
  }
  if (path.endsWith('/auth/me')) {
    return apiOk(userJson());
  }
  if (path.endsWith('/medications/logs')) {
    return apiOk(emptyPage());
  }
  if (path.endsWith('/medications')) {
    return apiOk(emptyPage());
  }
  if (path.endsWith('/nutrition/foods')) {
    return apiOk({
      'content': [
        {
          'id': 'b1111111-1111-1111-1111-111111111102',
          'name': 'Fish Amok (Amok Trey)',
          'nameKm': 'អាម៉ុកត្រី',
          'caloriesPer100g': 145,
          'proteinPer100g': 12,
          'carbohydratesPer100g': 4.5,
          'fatPer100g': 9,
          'sugarPer100g': 1.5,
          'fiberPer100g': 1.2,
        },
      ],
      'number': 0,
      'size': 100,
      'totalElements': 1,
      'totalPages': 1,
      'last': true,
    });
  }
  return apiError('unexpected ${options.method} ${options.uri}', status: 404);
}

class Harness {
  Harness({
    required this.preferences,
    required this.storage,
    required this.adapter,
  });

  final SharedPreferences preferences;
  final MemoryTokenStorage storage;
  final FakeAdapter adapter;
}

Future<Harness> pumpApp(
  WidgetTester tester,
  FakeHandler handler, {
  Map<String, Object> preferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final prefs = await SharedPreferences.getInstance();
  final storage = MemoryTokenStorage();
  final adapter = FakeAdapter(handler);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        tokenStorageProvider.overrideWithValue(storage),
        apiClientProvider.overrideWith((ref) {
          final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1/'));
          dio.httpClientAdapter = adapter;
          final client = ApiClient(storage, client: dio);
          ref.onDispose(() => client.dio.close(force: true));
          return client;
        }),
        appDatabaseProvider.overrideWith((ref) {
          final database = AppDatabase.forTesting(NativeDatabase.memory());
          ref.onDispose(database.close);
          return database;
        }),
      ],
      child: const LifeKhmerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return Harness(preferences: prefs, storage: storage, adapter: adapter);
}

void main() {
  testWidgets('fresh install shows onboarding and persists guest mode', (
    tester,
  ) async {
    final harness = await pumpApp(tester, baseHandler);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    await tester.tap(find.text(_km.onboardingSkip));
    await tester.pumpAndSettle();

    expect(find.byType(GuestDashboard), findsOneWidget);
    expect(harness.preferences.getBool('guest_mode'), isTrue);
    expect(harness.preferences.getBool('onboarding_seen'), isTrue);
  });

  testWidgets(
    'guest bottom navigation gates health and can continue as guest',
    (tester) async {
      final harness = await pumpApp(
        tester,
        baseHandler,
        preferences: const {'onboarding_seen': true, 'guest_mode': true},
      );

      expect(find.byType(GuestDashboard), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(GuestDashboard)),
      );
      final healthLabel = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(_km.navHealth),
      );
      await tester.tap(healthLabel);
      await tester.pumpAndSettle();

      expect(find.byType(AuthRequiredScreen), findsOneWidget);
      expect(
        container.read(authGateServiceProvider).pendingLocation,
        '/health',
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AuthRequiredScreen), findsOneWidget);
      expect(find.text(_km.authSignUp), findsOneWidget);

      await tester.tap(find.text(_km.guestContinueExploring));
      await tester.pumpAndSettle();
      expect(find.byType(GuestDashboard), findsOneWidget);
      expect(container.read(authGateServiceProvider).pendingLocation, isNull);
      expect(harness.preferences.getBool('guest_mode'), isTrue);
    },
  );

  testWidgets(
    'guest food catalog shows Khmer names and bundled images by default',
    (tester) async {
      await pumpApp(
        tester,
        baseHandler,
        preferences: const {'onboarding_seen': true, 'guest_mode': true},
      );

      final nutritionLabel = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(_km.navNutrition),
      );
      await tester.tap(nutritionLabel);
      await tester.pumpAndSettle();

      expect(find.text('អាម៉ុកត្រី'), findsOneWidget);
      final foodImage = find.byType(FoodImage);
      expect(foodImage, findsOneWidget);
      final image = tester.widget<Image>(
        find.descendant(of: foodImage, matching: find.byType(Image)),
      );
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/foods/fish_amok.jpg',
      );
    },
  );

  testWidgets('login resumes a pending protected route exactly once', (
    tester,
  ) async {
    final harness = await pumpApp(
      tester,
      baseHandler,
      preferences: const {'onboarding_seen': true, 'guest_mode': true},
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GuestDashboard)),
    );

    container.read(routerProvider).go('/medications');
    await tester.pumpAndSettle();
    expect(find.byType(AuthRequiredScreen), findsOneWidget);
    expect(
      container.read(authGateServiceProvider).pendingLocation,
      '/medications',
    );

    final signInOnGate = find.widgetWithText(FilledButton, _km.authSignIn);
    await tester.ensureVisible(signInOnGate);
    await tester.tap(signInOnGate);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), 'sokha@example.com');
    await tester.enterText(fields.at(1), 'password123');
    final submit = find.widgetWithText(FilledButton, _km.authSignIn);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.byType(MedicationScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(container.read(authGateServiceProvider).pendingLocation, isNull);
    expect(await harness.storage.readAccessToken(), 'access-1');
    expect(harness.preferences.getBool('guest_mode'), isFalse);
    expect(harness.preferences.getBool('onboarding_seen'), isTrue);
    final medicationRequests = harness.adapter.requests
        .where((request) => request.uri.path.endsWith('/medications'))
        .toList();
    expect(medicationRequests, isNotEmpty);
    for (final request in medicationRequests) {
      expect(request.headers['Authorization'], 'Bearer access-1');
    }
  });

  testWidgets('login screen lets the user change the server URL', (
    tester,
  ) async {
    final harness = await pumpApp(
      tester,
      baseHandler,
      preferences: const {'onboarding_seen': true},
    );
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.dns_outlined));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    final field = find.descendant(
      of: dialog,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(field, 'http://192.168.1.50:8090');
    await tester.tap(
      find.descendant(
        of: dialog,
        matching: find.widgetWithText(FilledButton, _km.commonSave),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      harness.preferences.getString('api_base_url'),
      'http://192.168.1.50:8090/api/v1/',
    );
    expect(find.text(_km.settingsServerUrlSaved), findsOneWidget);
  });

  testWidgets('failed login stays on login and shows a safe error', (
    tester,
  ) async {
    final harness = await pumpApp(tester, (options) {
      if (options.uri.path.endsWith('/auth/login')) {
        return apiError('Bad credentials', status: 401);
      }
      return baseHandler(options);
    }, preferences: const {'onboarding_seen': true});

    expect(find.byType(LoginScreen), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'sokha@example.com');
    await tester.enterText(fields.at(1), 'wrong-password');
    final submit = find.widgetWithText(FilledButton, _km.authSignIn);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(_km.errorUnauthorized), findsOneWidget);
    expect(find.text('Bad credentials'), findsNothing);
    expect(await harness.storage.readAccessToken(), isNull);
  });
}
