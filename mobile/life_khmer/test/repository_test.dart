import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_khmer/core/local/app_database.dart';
import 'package:life_khmer/core/network/api_client.dart';
import 'package:life_khmer/core/network/api_failure.dart';
import 'package:life_khmer/core/storage/token_storage.dart';
import 'package:life_khmer/features/authentication/data/auth_repository.dart';
import 'package:life_khmer/features/dashboard/data/dashboard_repository.dart';
import 'package:life_khmer/features/nutrition/data/nutrition_repository.dart';
import 'package:life_khmer/features/nutrition/domain/nutrition_models.dart';
import 'package:life_khmer/features/scan/data/food_analysis_repository.dart';
import 'package:life_khmer/features/family/data/family_repository.dart';
import 'package:life_khmer/features/health/data/health_repository.dart';
import 'package:life_khmer/features/health/domain/health_measurement.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support.dart';

class TestEnv {
  TestEnv({
    required this.preferences,
    required this.storage,
    required this.adapter,
    required this.dio,
    required this.client,
    required this.database,
  });

  final SharedPreferences preferences;
  final MemoryTokenStorage storage;
  final FakeAdapter adapter;
  final Dio dio;
  final ApiClient client;
  final AppDatabase database;
}

Future<TestEnv> createEnv(FakeHandler handler) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final storage = MemoryTokenStorage();
  final adapter = FakeAdapter(handler);
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1/'));
  dio.httpClientAdapter = adapter;
  final client = ApiClient(storage, client: dio);
  final database = AppDatabase.forTesting(NativeDatabase.memory());
  addTearDown(() async {
    dio.close(force: true);
    await database.close();
  });
  return TestEnv(
    preferences: preferences,
    storage: storage,
    adapter: adapter,
    dio: dio,
    client: client,
    database: database,
  );
}

void main() {
  group('AuthRepository', () {
    test(
      'login persists tokens/user and logout clears private session',
      () async {
        final env = await createEnv((options) {
          final path = options.uri.path;
          if (path.endsWith('/auth/login')) {
            expect(options.data, {
              'email': 'sokha@example.com',
              'password': 'password123',
            });
            return apiOk(loginJson());
          }
          if (path.endsWith('/auth/me')) {
            expect(options.headers['Authorization'], 'Bearer access-1');
            return apiOk(userJson());
          }
          if (path.endsWith('/auth/logout-all')) {
            expect(options.headers['Authorization'], 'Bearer access-1');
            return noContent();
          }
          if (path.endsWith('/auth/logout')) {
            expect(options.data, {'refreshToken': 'refresh-1'});
            return noContent();
          }
          return apiError('unexpected ${options.uri}', status: 500);
        });
        final repo = AuthRepository(env.client, env.storage, env.preferences);

        expect(await repo.hasStoredTokens(), isFalse);
        final user = await repo.login('  sokha@example.com ', 'password123');

        expect(user.id, loginJson()['userId']);
        expect(user.fullName, 'Sokha Test');
        expect(user.email, 'sokha@example.com');
        expect(user.preferredLanguage, 'en');
        expect(await env.storage.readAccessToken(), 'access-1');
        expect(await env.storage.readRefreshToken(), 'refresh-1');
        expect(repo.seenOnboarding, isFalse);
        expect(repo.persistedGuest, isFalse);
        expect((await repo.readCachedUser())?.fullName, 'Sokha Test');

        await repo.setGuestMode(true);
        expect(repo.persistedGuest, isTrue);
        expect(repo.seenOnboarding, isTrue);

        await repo.logout();
        expect(await env.storage.readAccessToken(), isNull);
        expect(await env.storage.readRefreshToken(), isNull);
        expect(env.preferences.getString(AuthRepository.cachedUserKey), isNull);
        expect(repo.persistedGuest, isFalse);
        expect(repo.seenOnboarding, isTrue);

        await env.storage.saveTokens(
          accessToken: 'access-1',
          refreshToken: 'r',
        );
        await repo.setGuestMode(true);
        await repo.logoutAll();
        expect(await env.storage.readAccessToken(), isNull);
        expect(repo.persistedGuest, isFalse);
        expect(
          env.adapter.requests.where(
            (r) => r.uri.path.endsWith('/auth/logout-all'),
          ),
          hasLength(1),
        );
      },
    );

    test('register posts profile fields then logs in', () async {
      var registerSeen = false;
      final env = await createEnv((options) {
        final path = options.uri.path;
        if (path.endsWith('/auth/register')) {
          registerSeen = true;
          expect(options.data, {
            'fullName': 'New User',
            'email': 'new@example.com',
            'password': 'password123',
            'dateOfBirth': '1990-01-02',
          });
          return apiOk({'id': 'acct-new'}, status: 201);
        }
        if (path.endsWith('/auth/login')) {
          return apiOk(loginJson());
        }
        if (path.endsWith('/auth/me')) {
          return apiOk(userJson());
        }
        return apiError('unexpected', status: 500);
      });
      final repo = AuthRepository(env.client, env.storage, env.preferences);

      final user = await repo.register(
        fullName: ' New User ',
        email: 'new@example.com',
        password: 'password123',
        dateOfBirth: '1990-01-02',
      );

      expect(registerSeen, isTrue);
      expect(user.fullName, 'Sokha Test');
      expect(await env.storage.readAccessToken(), 'access-1');
    });
  });

  group('NutritionRepository', () {
    test('caches catalog and serves offline search and food details', () async {
      final foods = [
        {
          'id': 'f1',
          'name': 'Oats',
          'caloriesPer100g': 389,
          'proteinPer100g': 16.9,
          'carbohydratesPer100g': 66.3,
          'fatPer100g': 6.9,
          'sugarPer100g': 0.9,
          'fiberPer100g': 10.6,
        },
        {
          'id': 'f2',
          'name': 'Brown Rice',
          'nameKm': 'បាយអង្ករត្នោត',
          'caloriesPer100g': 123,
          'proteinPer100g': 2.7,
          'carbohydratesPer100g': 25.6,
          'fatPer100g': 0.9,
          'sugarPer100g': 0.2,
          'fiberPer100g': 1.6,
        },
      ];
      var online = true;
      final env = await createEnv((options) {
        final path = options.uri.path;
        if (!online) return apiError('offline', status: 503);
        if (path.endsWith('/nutrition/foods')) {
          expect(options.queryParameters['page'], 0);
          expect(options.queryParameters['size'], 100);
          return apiOk({
            'content': foods,
            'number': 0,
            'size': 100,
            'totalElements': 2,
            'totalPages': 1,
            'last': true,
          });
        }
        if (path.endsWith('/nutrition/foods/f2')) return apiOk(foods[1]);
        return apiError('unexpected', status: 404);
      });
      final repo = NutritionRepository(env.client, env.database);

      final initial = await repo.searchFoods('');
      expect(initial.fromCache, isFalse);
      expect(initial.foods.map((f) => f.name), ['Oats', 'Brown Rice']);
      expect(await env.database.getCachedFoods(), hasLength(2));

      online = false;
      final cached = await repo.searchFoods('');
      expect(cached.fromCache, isTrue);
      expect(cached.foods, hasLength(2));

      final filtered = await repo.searchFoods('  oat ');
      expect(filtered.fromCache, isTrue);
      expect(filtered.foods.single.name, 'Oats');

      final khmerFiltered = await repo.searchFoods('បាយអង្ករ');
      expect(khmerFiltered.fromCache, isTrue);
      expect(khmerFiltered.foods.single.name, 'Brown Rice');

      final detail = await repo.getFood('f2');
      expect(detail.name, 'Brown Rice');
      expect(detail.nameKm, 'បាយអង្ករត្នោត');
      expect(detail.caloriesPer100g, 123);

      await env.database.clearPrivateCaches();
      expect(await env.database.getCachedFoods(), hasLength(2));
    });

    test(
      'does not serve cached foods after an unauthorized response',
      () async {
        final env = await createEnv((options) {
          return apiError('expired', status: 401);
        });
        await env.database.replaceCachedFoods([
          (
            id: 'f1',
            payload: '{"id":"f1","name":"Oats","caloriesPer100g":389,"proteinPer100g":0,"carbohydratesPer100g":0,"fatPer100g":0,"sugarPer100g":0,"fiberPer100g":0}',
          ),
        ]);
        final repo = NutritionRepository(env.client, env.database);

        await expectLater(
          repo.searchFoods(''),
          throwsA(
            isA<ApiFailure>().having(
              (failure) => failure.kind,
              'kind',
              ApiFailureKind.unauthorized,
            ),
          ),
        );
      },
    );

    test('logs custom food and reads daily sugar limit from summary', () async {
      final env = await createEnv((options) {
        final path = options.uri.path;
        if (path.endsWith('/nutrition/meals/custom')) {
          expect(options.method, 'POST');
          expect(options.data, {
            'foodName': 'Rice',
            'mealType': 'LUNCH',
            'portionGrams': 100.0,
            'consumedAt': '2026-12-18T12:30:00',
            'calories': 0.0,
            'protein': 0.0,
            'carbohydrates': 0.0,
            'fat': 0.0,
            'sugar': 7.0,
            'fiber': 0.0,
            'notes': 'Lunch rice',
          });
          return apiOk({
            'id': 'meal-custom-1',
            'mealType': 'LUNCH',
            'foodName': 'Rice',
            'portionGrams': 100,
            'calories': 0,
            'protein': 0,
            'carbohydrates': 0,
            'fat': 0,
            'sugar': 7,
            'fiber': 0,
            'consumedAt': '2026-12-18T12:30:00',
            'notes': 'Lunch rice',
          }, status: 201);
        }
        if (path.endsWith('/nutrition/summary')) {
          expect(options.queryParameters['date'], '2026-12-18');
          return apiOk({
            'date': '2026-12-18',
            'calories': 1200,
            'protein': 50,
            'carbohydrates': 150,
            'fat': 40,
            'sugar': 27,
            'fiber': 12,
            'dailySugarLimitG': 30,
          });
        }
        return apiError('unexpected', status: 404);
      });
      final repo = NutritionRepository(env.client, env.database);

      final meal = await repo.createCustomMeal(
        foodName: ' Rice ',
        mealType: MealType.lunch,
        sugar: 7,
        consumedAt: DateTime(2026, 12, 18, 12, 30),
        notes: 'Lunch rice',
      );
      expect(meal.id, 'meal-custom-1');
      expect(meal.foodName, 'Rice');
      expect(meal.sugar, 7);

      final summary = await repo.getDailySummary(DateTime(2026, 12, 18));
      expect(summary.dailySugarLimitG, 30);
      expect(summary.sugar, 27);
      expect(summary.sugarRemaining, 3);
      expect(summary.isSugarOverLimit, isFalse);
    });
  });

  group('DashboardRepository', () {
    final summaryJson = <String, dynamic>{
      'userId': 'u1',
      'fullName': 'Sokha Test',
      'greeting': 'Good morning',
      'preferredLanguage': 'en',
      'heightCm': 165.5,
      'weightKg': 58.2,
      'targetCalories': 2000,
      'dailyNutrition': {
        'date': '2026-12-18',
        'calories': 1200,
        'protein': 55,
        'carbohydrates': 150,
        'fat': 40,
        'sugar': 22,
        'fiber': 18,
      },
      'latestMeasurements': {
        'weight': {
          'id': 'm1',
          'measurementType': 'WEIGHT',
          'value': 58.2,
          'unit': 'kg',
          'recordedAt': '2026-12-18T08:00:00',
          'notes': null,
          'createdAt': '2026-12-18T08:00:00',
          'updatedAt': null,
        },
      },
      'recentMeals': [
        {
          'id': 'r1',
          'foodName': 'Brown Rice',
          'mealType': 'LUNCH',
          'calories': 350,
          'consumedAt': '2026-12-18T12:00:00',
        },
      ],
      'activeMedications': [
        {
          'id': 'med1',
          'name': 'Vitamin D',
          'dosage': '1000 IU',
          'frequency': 'Once daily',
          'startDate': '2026-01-01',
          'active': true,
        },
      ],
      'upcomingAppointments': [
        {
          'id': 'appt1',
          'doctorName': 'Dr. Chan',
          'healthcareFacility': 'Clinic',
          'appointmentTime': '2026-12-20T09:00:00',
          'purpose': 'Checkup',
          'status': 'SCHEDULED',
          'reminderMinutesBefore': 30,
        },
      ],
      'totalAppointmentsCount': 1,
      'totalMedicationsCount': 1,
    };

    test(
      'parses summary and falls back to cached dashboard when offline',
      () async {
        var online = true;
        final env = await createEnv((options) {
          if (!online) return apiError('offline', status: 503);
          if (options.uri.path.endsWith('/dashboard/summary')) {
            return apiOk(summaryJson);
          }
          return apiError('unexpected', status: 404);
        });
        final repo = DashboardRepository(env.client, env.database);

        final fresh = await repo.getSummary('u1');
        expect(fresh.fullName, 'Sokha Test');
        expect(fresh.greeting, 'Good morning');
        expect(fresh.targetCalories, 2000);
        expect(fresh.dailyNutrition.calories, 1200);
        expect(fresh.latestMeasurements['weight']?.unit, 'kg');
        expect(fresh.recentMeals.single.foodName, 'Brown Rice');
        expect(fresh.activeMedications.single.name, 'Vitamin D');
        expect(fresh.upcomingAppointments.single.doctorName, 'Dr. Chan');
        expect(await env.database.getCachedDashboard('u1'), isNotNull);

        online = false;
        final cached = await repo.getSummary('u1');
        expect(cached.greeting, 'Good morning');
        expect(cached.recentMeals.single.calories, 350);
        expect(cached.upcomingAppointments.single.reminderMinutesBefore, 30);

        await env.database.clearPrivateCaches();
        await expectLater(
          repo.getSummary('u1'),
          throwsA(
            isA<ApiFailure>().having(
              (failure) => failure.kind,
              'kind',
              ApiFailureKind.unavailable,
            ),
          ),
        );
      },
    );

    test(
      'fetches public guest info and health tips without a query leak',
      () async {
        final env = await createEnv((options) {
          if (options.uri.path.endsWith('/dashboard/guest-info')) {
            return apiOk({
              'appName': 'LifeKhmer',
              'tagline': 'Healthy living',
              'features': ['Calorie diary'],
              'callToAction': 'Sign in',
            });
          }
          if (options.uri.path.endsWith('/public/health-tips')) {
            expect(options.queryParameters, isEmpty);
            return apiOk([healthTipJson()]);
          }
          return apiError('unexpected', status: 404);
        });
        final repo = DashboardRepository(env.client, env.database);

        final info = await repo.getGuestInfo();
        final tips = await repo.getHealthTips();
        expect(info.appName, 'LifeKhmer');
        expect(tips.single.localizedTitle('km'), 'ញ៉ាំទឹក');
      },
    );
  });

  group('FoodAnalysisRepository', () {
    test('uploads multipart image and confirms analysis into a meal', () async {
      final env = await createEnv((options) {
        final path = options.uri.path;
        if (path.endsWith('/food-analysis/analyze')) {
          expect(options.method, 'POST');
          expect(options.contentType, startsWith('multipart/form-data'));
          final form = options.data as FormData;
          expect(form.files.single.key, 'image');
          expect(form.files.single.value.filename, 'meal.jpg');
          expect(form.files.single.value.contentType?.mimeType, 'image/jpeg');
          return apiOk({
            'id': 'analysis-1',
            'imageUrl': '/uploads/meal.jpg',
            'detectedFoodName': 'Chicken rice',
            'confidence': 0.92,
            'status': 'COMPLETED',
            'estimatedCalories': 520,
            'estimatedProtein': 30,
            'estimatedCarbohydrates': 65,
            'estimatedSugar': 8,
            'estimatedFat': 14,
            'suggestedPortionGrams': 300,
            'vitamins': [
              {
                'name': 'Vitamin A',
                'amount': '120',
                'unit': 'µg',
                'dailyValuePercent': 13,
              },
              {'name': 'Iron', 'amount': '2', 'unit': 'mg'},
            ],
            'recommendation': 'LIMIT',
            'recommendationReason': 'High in sugar and should be eaten less often.',
            'isEstimate': true,
            'disclaimer': 'Estimated values',
            'createdAt': '2026-12-18T12:00:00',
          }, status: 201);
        }
        if (path.endsWith('/food-analysis/analysis-1/confirm')) {
          expect(options.data, {
            'mealType': 'LUNCH',
            'customFoodName': 'Chicken rice',
            'portionGrams': 300.0,
            'consumedAt': '2026-12-18T12:30:00',
            'notes': 'Lunch',
          });
          return apiOk({
            'id': 'meal-1',
            'mealType': 'LUNCH',
            'foodName': 'Chicken rice',
            'portionGrams': 300,
            'calories': 520,
            'protein': 30,
            'carbohydrates': 65,
            'fat': 14,
            'sugar': 4,
            'fiber': 3,
            'consumedAt': '2026-12-18T12:30:00',
            'notes': 'Lunch',
          }, status: 201);
        }
        return apiError('unexpected', status: 404);
      });
      final repo = FoodAnalysisRepository(env.client);

      final analysis = await repo.analyze(
        bytes: [1, 2, 3],
        filename: 'meal.jpg',
        mimeType: 'image/jpeg',
      );
      expect(analysis.id, 'analysis-1');
      expect(analysis.estimatedCalories, 520);
      expect(analysis.estimatedSugar, 8);
      expect(analysis.vitamins, hasLength(2));
      expect(analysis.vitamins.first.name, 'Vitamin A');
      expect(analysis.vitamins.first.amountLabel, '120 µg');
      expect(analysis.vitamins.first.dailyValuePercent, 13);
      expect(analysis.recommendation, 'LIMIT');
      expect(analysis.recommendationReason, contains('sugar'));

      final meal = await repo.confirm(
        analysisId: analysis.id,
        mealType: MealType.lunch,
        portionGrams: 300,
        consumedAt: DateTime(2026, 12, 18, 12, 30),
        customFoodName: 'Chicken rice',
        notes: 'Lunch',
      );
      expect(meal.id, 'meal-1');
      expect(meal.foodName, 'Chicken rice');
    });
  });

  group('FamilyRepository', () {
    test('lists, creates and updates family members', () async {
      final env = await createEnv((options) {
        final path = options.uri.path;
        if (path.endsWith('/family-members') && options.method == 'GET') {
          return apiOk([
            {
              'id': 'fm1',
              'fullName': 'Mother',
              'relationship': 'Parent',
              'dateOfBirth': '1965-04-10',
              'gender': 'FEMALE',
              'dailySugarLimitG': 25,
            },
          ]);
        }
        if (path.endsWith('/family-members') && options.method == 'POST') {
          expect(options.data, {
            'fullName': 'Father',
            'relationship': 'Parent',
            'dateOfBirth': '1960-01-01',
            'gender': 'MALE',
            'dailySugarLimitG': 30.0,
          });
          return apiOk({
            'id': 'fm2',
            'fullName': 'Father',
            'relationship': 'Parent',
            'dateOfBirth': '1960-01-01',
            'gender': 'MALE',
            'dailySugarLimitG': 30,
          }, status: 201);
        }
        if (path.endsWith('/family-members/fm2') && options.method == 'PUT') {
          expect(options.data['dailySugarLimitG'], 20.0);
          return apiOk({
            'id': 'fm2',
            'fullName': 'Father',
            'relationship': 'Parent',
            'dailySugarLimitG': 20,
          });
        }
        if (path.endsWith('/family-members/fm2') && options.method == 'DELETE') {
          return noContent();
        }
        return apiError('unexpected ${options.method} ${options.uri}', status: 404);
      });
      final repo = FamilyRepository(env.client);

      final list = await repo.list();
      expect(list.single.fullName, 'Mother');
      expect(list.single.dailySugarLimitG, 25);

      final created = await repo.create(
        fullName: 'Father',
        relationship: 'Parent',
        dateOfBirth: '1960-01-01',
        gender: 'MALE',
        dailySugarLimitG: 30,
      );
      expect(created.id, 'fm2');

      final updated = await repo.update(
        id: 'fm2',
        fullName: 'Father',
        relationship: 'Parent',
        dailySugarLimitG: 20,
      );
      expect(updated.dailySugarLimitG, 20);

      await repo.delete('fm2');
    });
  });

  group('HealthRepository family measurements', () {
    test('creates and lists measurements for a family member', () async {
      final env = await createEnv((options) {
        final path = options.uri.path;
        if (path.endsWith('/health/measurements') && options.method == 'POST') {
          expect(options.data['familyMemberId'], 'fm1');
          return apiOk({
            'id': 'm1',
            'familyMemberId': 'fm1',
            'measurementType': 'WEIGHT',
            'value': 56.5,
            'unit': 'kg',
            'recordedAt': '2026-12-18T08:00:00',
          }, status: 201);
        }
        if (path.endsWith('/health/measurements') && options.method == 'GET') {
          expect(options.queryParameters['familyMemberId'], 'fm1');
          return apiOk({
            'content': [
              {
                'id': 'm1',
                'familyMemberId': 'fm1',
                'measurementType': 'WEIGHT',
                'value': 56.5,
                'unit': 'kg',
                'recordedAt': '2026-12-18T08:00:00',
              },
            ],
            'number': 0,
            'size': 100,
            'totalElements': 1,
            'totalPages': 1,
            'last': true,
          });
        }
        return apiError('unexpected', status: 404);
      });
      final repo = HealthRepository(env.client);

      final created = await repo.create(
        type: MeasurementType.weight,
        value: 56.5,
        recordedAt: DateTime(2026, 12, 18, 8),
        familyMemberId: 'fm1',
      );
      expect(created.value, 56.5);

      final list = await repo.list(familyMemberId: 'fm1');
      expect(list, hasLength(1));
    });
  });
}
