import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_khmer/core/l10n/domain_labels.dart';
import 'package:life_khmer/core/l10n/food_localization.dart';
import 'package:life_khmer/core/l10n/l10n.dart';
import 'package:life_khmer/core/network/api_failure.dart';
import 'package:life_khmer/core/network/page_result.dart';
import 'package:life_khmer/core/utils/formatters.dart';
import 'package:life_khmer/features/appointment/domain/appointment_models.dart';
import 'package:life_khmer/features/authentication/domain/app_user.dart';
import 'package:life_khmer/features/dashboard/domain/dashboard_models.dart';
import 'package:life_khmer/features/health/domain/health_measurement.dart';
import 'package:life_khmer/features/medication/domain/medication_models.dart';
import 'package:life_khmer/features/nutrition/domain/nutrition_models.dart';
import 'package:life_khmer/features/scan/domain/food_analysis.dart';
import 'package:life_khmer/features/symptoms/domain/symptom_record.dart';
import 'package:life_khmer/localization/generated/app_localizations.dart';

import 'test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PageResult', () {
    test('parses Spring page envelopes', () {
      final page = PageResult.fromJson({
        'content': [
          {
            'id': 'f1',
            'name': 'Rice',
            'caloriesPer100g': 130.5,
            'proteinPer100g': 2.7,
            'carbohydratesPer100g': 28.2,
            'fatPer100g': 0.3,
            'sugarPer100g': 0.1,
            'fiberPer100g': 0.4,
          },
        ],
        'number': 0,
        'size': 20,
        'totalElements': 1,
        'totalPages': 1,
        'last': true,
      }, Food.fromJson);

      expect(page.items, hasLength(1));
      expect(page.items.single.name, 'Rice');
      expect(page.items.single.caloriesPer100g, 130.5);
      expect(page.hasNext, isFalse);
      expect(page.totalElements, 1);
      expect(page.size, 20);
    });

    test('infers next page from totalPages and handles missing data', () {
      final page = PageResult<int>.fromJson({
        'page': 1,
        'size': 10,
        'totalPages': 3,
      }, (_) => 1);
      expect(page.hasNext, isTrue);
      expect(page.page, 1);

      final empty = PageResult<int>.fromJson(null, (_) => 1);
      expect(empty.items, isEmpty);
      expect(empty.hasNext, isFalse);
    });
  });

  group('ApiFailure', () {
    test('maps Dio errors and status codes without leaking raw payloads', () {
      final options = RequestOptions(path: '/api/v1/test');
      ExpectFailure create({
        required DioExceptionType type,
        int? status,
        Object? data,
      }) {
        final response = status == null
            ? null
            : Response<dynamic>(
                requestOptions: options,
                statusCode: status,
                data: data,
              );
        return ExpectFailure(
          ApiFailure.from(
            DioException(
              requestOptions: options,
              type: type,
              response: response,
            ),
          ),
        );
      }

      expect(
        create(type: DioExceptionType.transformTimeout).failure.kind,
        ApiFailureKind.timeout,
      );
      expect(
        create(type: DioExceptionType.connectionTimeout).failure.kind,
        ApiFailureKind.timeout,
      );
      expect(
        create(type: DioExceptionType.connectionError).failure.kind,
        ApiFailureKind.network,
      );
      expect(
        create(type: DioExceptionType.cancel).failure.kind,
        ApiFailureKind.cancelled,
      );
      expect(
        create(
          type: DioExceptionType.badResponse,
          status: 409,
          data: {'message': 'Already exists'},
        ).failure.kind,
        ApiFailureKind.conflict,
      );
      expect(
        create(
          type: DioExceptionType.badResponse,
          status: 409,
          data: {'message': 'Already exists'},
        ).failure.detail,
        'Already exists',
      );
      expect(
        create(type: DioExceptionType.badResponse, status: 413).failure.kind,
        ApiFailureKind.validation,
      );
      expect(
        create(type: DioExceptionType.badResponse, status: 429).failure.kind,
        ApiFailureKind.rateLimited,
      );
      expect(
        create(type: DioExceptionType.badResponse, status: 503).failure.kind,
        ApiFailureKind.unavailable,
      );
      expect(
        create(type: DioExceptionType.badResponse, status: 500).failure.kind,
        ApiFailureKind.server,
      );
      expect(
        create(type: DioExceptionType.badResponse, status: 401).failure.kind,
        ApiFailureKind.unauthorized,
      );

      final unknown = ApiFailure.from(
        DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
          message: 'socket closed',
        ),
      );
      expect(unknown.kind, ApiFailureKind.network);
      expect(unknown.detail, 'socket closed');

      const existing = ApiFailure(kind: ApiFailureKind.notFound);
      expect(identical(ApiFailure.from(existing), existing), isTrue);
      expect(ApiFailure.from(Exception('boom')).kind, ApiFailureKind.unknown);
    });

    test('maps every failure kind to a safe localized message', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final expected = {
        ApiFailureKind.network: en.errorNetwork,
        ApiFailureKind.timeout: en.errorTimeout,
        ApiFailureKind.cancelled: en.errorUnknown,
        ApiFailureKind.unauthorized: en.errorUnauthorized,
        ApiFailureKind.forbidden: en.errorForbidden,
        ApiFailureKind.notFound: en.errorNotFound,
        ApiFailureKind.validation: en.errorValidation,
        ApiFailureKind.conflict: en.errorConflict,
        ApiFailureKind.rateLimited: en.errorRateLimited,
        ApiFailureKind.unavailable: en.errorUnavailable,
        ApiFailureKind.server: en.errorServer,
        ApiFailureKind.unknown: en.errorUnknown,
      };
      for (final entry in expected.entries) {
        expect(
          en.messageFor(ApiFailure(kind: entry.key)),
          entry.value,
          reason: entry.key.name,
        );
      }
    });
  });

  group('formatters', () {
    test('formats API dates consistently', () {
      final date = DateTime(2026, 3, 5, 9, 7, 3);
      expect(formatApiDate(date), '2026-03-05');
      expect(formatApiDateTime(date), '2026-03-05T09:07:03');
      expect(dateOnly(date), DateTime(2026, 3, 5));
      expect(isSameDay(date, DateTime(2026, 3, 5, 23, 59)), isTrue);
      expect(isSameDay(date, DateTime(2026, 3, 6)), isFalse);
      expect(formatDate(date), contains('2026'));
      expect(formatTime(date), isNotEmpty);
    });
  });

  group('domain models', () {
    test('parse health and nutrition responses from backend field names', () {
      final measurement = HealthMeasurement.fromJson({
        'id': 'm1',
        'measurementType': 'BLOOD_PRESSURE',
        'value': 120,
        'secondaryValue': 80,
        'unit': 'mmHg',
        'recordedAt': '2026-12-18T08:30:00',
        'notes': 'Morning',
        'createdAt': '2026-12-18T08:31:00',
        'updatedAt': null,
      });
      expect(measurement.type, MeasurementType.bloodPressure);
      expect(measurement.value, 120);
      expect(measurement.secondaryValue, 80);
      expect(measurement.recordedAt, DateTime(2026, 12, 18, 8, 30));

      final food = Food.fromJson({
        'id': 'f1',
        'name': 'Brown rice',
        'nameKm': 'បាយអង្ករត្នោត',
        'caloriesPer100g': '130.5',
        'proteinPer100g': 2.7,
        'carbohydratesPer100g': 28.2,
        'fatPer100g': 0.3,
        'sugarPer100g': 0.1,
        'fiberPer100g': 0.4,
      });
      expect(food.caloriesPer100g, 130.5);
      expect(food.nameKm, 'បាយអង្ករត្នោត');
      final roundTrip = Food.fromJson(food.toJson());
      expect(roundTrip.name, food.name);
      expect(roundTrip.nameKm, food.nameKm);
      expect(roundTrip.caloriesPer100g, food.caloriesPer100g);

      final meal = Meal.fromJson({
        'id': 'meal1',
        'mealType': 'BREAKFAST',
        'foodName': 'Brown rice',
        'portionGrams': 150,
        'calories': 195.75,
        'protein': 4.05,
        'carbohydrates': 42.3,
        'fat': 0.45,
        'sugar': 0.15,
        'fiber': 0.6,
        'consumedAt': '2026-12-18T07:45:00',
        'notes': null,
      });
      expect(meal.mealType, MealType.breakfast);
      expect(meal.calories, 195.75);

      final summary = NutritionSummary.fromJson({
        'date': '2026-12-18',
        'calories': 195.75,
        'protein': 4.05,
        'carbohydrates': 42.3,
        'fat': 0.45,
        'sugar': 0.15,
        'fiber': 0.6,
      });
      expect(summary.date, '2026-12-18');
      expect(summary.calories, 195.75);
      expect(NutritionSummary.empty.calories, 0);
    });

    test('parse account, medication, appointment, symptom and scan data', () {
      final user = AppUser.fromJson(userJson());
      expect(user.id, userJson()['userId']);
      expect(user.dateOfBirth, '1995-05-12');
      expect(user.heightCm, 165.5);
      expect(user.toJson()['preferredLanguage'], 'en');

      final med = Medication.fromJson({
        'id': 'med1',
        'name': 'Vitamin D',
        'dosage': '1000 IU',
        'frequency': 'Once daily',
        'instructions': 'After food',
        'startDate': '2026-01-01',
        'endDate': null,
        'active': true,
        'createdAt': '2026-01-01T08:00:00',
        'updatedAt': '2026-01-01T08:00:00',
      });
      expect(med.active, isTrue);
      expect(med.startDate, '2026-01-01');

      final log = MedicationLog.fromJson({
        'id': 'log1',
        'medicationId': 'med1',
        'medicationName': 'Vitamin D',
        'scheduledTime': '2026-12-18T09:00:00',
        'takenAt': '2026-12-18T09:05:00',
        'status': 'TAKEN',
        'notes': null,
        'createdAt': '2026-12-18T09:05:00',
      });
      expect(log.status, 'TAKEN');
      expect(log.medicationName, 'Vitamin D');

      final appointment = Appointment.fromJson({
        'id': 'appt1',
        'doctorName': 'Dr. Chan',
        'healthcareFacility': 'Clinic',
        'appointmentTime': '2026-12-20T09:00:00',
        'purpose': 'Checkup',
        'status': 'CANCELLED',
        'notes': null,
        'reminderMinutesBefore': 60,
        'createdAt': null,
        'updatedAt': null,
      });
      expect(appointment.reminderMinutesBefore, 60);
      expect(appointment.isCancelled, isTrue);
      expect(appointment.isCompleted, isFalse);

      final symptom = SymptomRecord.fromJson({
        'id': 'sym1',
        'symptomName': 'Headache',
        'severity': 4,
        'notes': 'Mild',
        'recordedAt': '2026-12-18T10:00:00',
        'createdAt': '2026-12-18T10:00:00',
        'updatedAt': null,
      });
      expect(symptom.severity, 4);

      final analysis = FoodAnalysis.fromJson({
        'id': 'a1',
        'imageUrl': '/uploads/food.jpg',
        'detectedFoodName': 'Chicken rice',
        'confidence': 0.91,
        'status': 'COMPLETED',
        'estimatedCalories': 520,
        'estimatedProtein': 30,
        'estimatedCarbohydrates': 65,
        'estimatedSugar': 8,
        'estimatedFat': 14,
        'suggestedPortionGrams': 300,
        'isEstimate': true,
        'disclaimer': 'Estimated values',
        'createdAt': '2026-12-18T12:00:00',
      });
      expect(analysis.isEstimate, isTrue);
      expect(analysis.estimatedSugar, 8);
      expect(analysis.suggestedPortionGrams, 300);

      final guestInfo = GuestDashboardInfo.fromJson({
        'appName': 'LifeKhmer',
        'tagline': 'Healthy living',
        'features': ['Calorie diary', 'Health tracking'],
        'callToAction': 'Sign in',
      });
      expect(guestInfo.features, hasLength(2));

      final tip = HealthTip.fromJson(healthTipJson());
      expect(tip.localizedTitle('en'), 'Drink water');
      expect(tip.localizedTitle('km'), 'ញ៉ាំទឹក');
      expect(tip.localizedDescription('km'), isNotEmpty);
    });
  });

  group('localization', () {
    test('domain labels are localized', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final km = lookupAppLocalizations(const Locale('km'));

      expect(
        en.measurementTypeName(MeasurementType.weight),
        en.healthTypeWeight,
      );
      expect(en.measurementTypeName(MeasurementType.other), en.healthTypeOther);
      expect(en.mealTypeName(MealType.dinner), en.nutritionDinner);
      expect(en.appointmentStatusName('cancelled'), en.apptStatusCancelled);
      expect(en.appointmentStatusName('COMPLETED'), en.apptStatusCompleted);
      expect(en.appointmentStatusName('scheduled'), en.apptStatusScheduled);
      expect(en.medicationLogStatusName('MISSED'), en.medStatusMissed);
      expect(en.medicationLogStatusName('SKIPPED'), en.medStatusSkipped);
      expect(en.medicationLogStatusName('TAKEN'), en.medStatusTaken);
      expect(en.authSignOutAll, isNotEmpty);
      expect(en.nutritionMeals, isNotEmpty);
      expect(en.scanAnalyze, isNotEmpty);
      expect(en.healthMeasurementType, isNotEmpty);
      expect(
        km.measurementTypeName(MeasurementType.weight),
        km.healthTypeWeight,
      );
      expect(km.authSignOutAll, isNot(en.authSignOutAll));
    });

    test('maps known Cambodian dishes to Khmer names and image assets', () {
      expect(knownFoodKhmerName('Fish Amok (Amok Trey)'), 'អាម៉ុកត្រី');
      expect(
        knownFoodKhmerName('Somlor Korko (Khmer Vegetable Stew)'),
        'សម្លកកូរ',
      );
      expect(knownFoodKhmerName('Kuy Teav Phnom Penh'), 'គុយទាវភ្នំពេញ');
      expect(
        knownFoodKhmerName('Bai Sach Chrouk (Pork with Broken Rice)'),
        'បាយសាច់ជ្រូក',
      );
      expect(knownFoodKhmerName('Beef Lok Lak'), 'ឡុកឡាក់សាច់គោ');
      expect(knownFoodKhmerName('Num Banh Chok'), 'នំបញ្ចុក');
      expect(knownFoodKhmerName('Fresh Khmer Mango (Svaay)'), 'ផ្លែស្វាយខ្មែរ');
      expect(
        knownFoodKhmerName('Banana Flower Salad (Gnoam Chrouk)'),
        'ញាំត្រយូងចេក',
      );
      expect(
        knownFoodKhmerName('Cha Kroeung (Lemongrass Beef Stir-Fry)'),
        'ឆាគ្រឿងសាច់គោ',
      );
      expect(knownFoodKhmerName('Banh Chiao (Khmer Savory Crepe)'), 'បាញ់ឆែវ');
      expect(knownFoodKhmerName('Green Mango Salad (Niam Svaay)'), 'ញាំស្វាយ');
      expect(
        knownFoodKhmerName('Num Chek Chien (Banana Fritters)'),
        'នំចេកចៀន',
      );
      expect(
        knownFoodKhmerName('Kuy Teav Kho (Dried Phnom Penh Noodles)'),
        'គុយទាវខ',
      );
      expect(knownFoodKhmerName('Unknown dish'), isNull);

      expect(
        knownFoodAssetPath('Fish Amok (Amok Trey)'),
        'assets/images/foods/fish_amok.jpg',
      );
      expect(
        knownFoodAssetPath('Green Mango Salad (Niam Svaay)'),
        'assets/images/foods/green_mango_salad.jpg',
      );
      expect(
        knownFoodAssetPath('Kuy Teav Kho (Dried Phnom Penh Noodles)'),
        'assets/images/foods/kuy_teav_kho.jpg',
      );
      expect(knownFoodAssetPath('Unknown dish'), isNull);
    });

    test('English and Khmer ARB files have identical non-empty keys', () {
      final en = jsonDecode(
        File('lib/localization/arb/app_en.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final km = jsonDecode(
        File('lib/localization/arb/app_km.arb').readAsStringSync(),
      ) as Map<String, dynamic>;

      expect(en.keys.toSet(), km.keys.toSet());
      for (final key in en.keys) {
        expect(en[key], isA<String>(), reason: 'English value for $key');
        expect(km[key], isA<String>(), reason: 'Khmer value for $key');
        expect((en[key] as String).trim(), isNotEmpty, reason: key);
        expect((km[key] as String).trim(), isNotEmpty, reason: key);
      }
    });
  });
}

class ExpectFailure {
  const ExpectFailure(this.failure);
  final ApiFailure failure;
}
