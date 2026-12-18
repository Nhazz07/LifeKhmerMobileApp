import '../../../features/appointment/domain/appointment_models.dart';
import '../../../features/health/domain/health_measurement.dart';
import '../../../features/medication/domain/medication_models.dart';
import '../../../features/nutrition/domain/nutrition_models.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.userId,
    required this.fullName,
    required this.greeting,
    required this.preferredLanguage,
    required this.dailyNutrition,
    required this.targetCalories,
    required this.latestMeasurements,
    required this.recentMeals,
    required this.activeMedications,
    required this.upcomingAppointments,
    required this.totalAppointmentsCount,
    required this.totalMedicationsCount,
    this.heightCm,
    this.weightKg,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final latest = <String, HealthMeasurement>{};
    final rawLatest = json['latestMeasurements'];
    if (rawLatest is Map) {
      for (final entry in rawLatest.entries) {
        final value = entry.value;
        if (value is Map) {
          latest[entry.key.toString()] = HealthMeasurement.fromJson(
            Map<String, dynamic>.from(value),
          );
        }
      }
    }

    final rawMeals = json['recentMeals'];
    final recentMeals = <RecentMeal>[];
    if (rawMeals is List) {
      for (final entry in rawMeals) {
        if (entry is Map) {
          recentMeals.add(
            RecentMeal.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final rawMedications = json['activeMedications'];
    final activeMedications = <Medication>[];
    if (rawMedications is List) {
      for (final entry in rawMedications) {
        if (entry is Map) {
          activeMedications.add(
            Medication.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final rawAppointments = json['upcomingAppointments'];
    final upcomingAppointments = <Appointment>[];
    if (rawAppointments is List) {
      for (final entry in rawAppointments) {
        if (entry is Map) {
          upcomingAppointments.add(
            Appointment.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final rawNutrition = json['dailyNutrition'];
    final nutrition = rawNutrition is Map
        ? NutritionSummary.fromJson(Map<String, dynamic>.from(rawNutrition))
        : NutritionSummary.empty;

    return DashboardSummary(
      userId: json['userId'].toString(),
      fullName: json['fullName'] as String? ?? '',
      greeting: json['greeting'] as String? ?? '',
      preferredLanguage: json['preferredLanguage'] as String? ?? 'en',
      heightCm: _toDoubleOrNull(json['heightCm']),
      weightKg: _toDoubleOrNull(json['weightKg']),
      dailyNutrition: nutrition,
      targetCalories: _toDoubleOrNull(json['targetCalories']) ?? 2000,
      latestMeasurements: latest,
      recentMeals: recentMeals,
      activeMedications: activeMedications,
      upcomingAppointments: upcomingAppointments,
      totalAppointmentsCount: _toInt(json['totalAppointmentsCount']),
      totalMedicationsCount: _toInt(json['totalMedicationsCount']),
    );
  }

  final String userId;
  final String fullName;
  final String greeting;
  final String preferredLanguage;
  final double? heightCm;
  final double? weightKg;
  final NutritionSummary dailyNutrition;
  final double targetCalories;
  final Map<String, HealthMeasurement> latestMeasurements;
  final List<RecentMeal> recentMeals;
  final List<Medication> activeMedications;
  final List<Appointment> upcomingAppointments;
  final int totalAppointmentsCount;
  final int totalMedicationsCount;

  static double? _toDoubleOrNull(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class RecentMeal {
  const RecentMeal({
    required this.id,
    required this.foodName,
    required this.mealType,
    required this.calories,
    required this.consumedAt,
  });

  factory RecentMeal.fromJson(Map<String, dynamic> json) {
    return RecentMeal(
      id: json['id'].toString(),
      foodName: json['foodName'] as String? ?? '',
      mealType: MealType.fromApi(json['mealType'] as String?),
      calories: _toDouble(json['calories']),
      consumedAt: DateTime.parse(json['consumedAt'] as String),
    );
  }

  final String id;
  final String foodName;
  final MealType mealType;
  final double calories;
  final DateTime consumedAt;

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

class GuestDashboardInfo {
  const GuestDashboardInfo({
    required this.appName,
    required this.tagline,
    required this.features,
    required this.callToAction,
  });

  factory GuestDashboardInfo.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    return GuestDashboardInfo(
      appName: json['appName'] as String? ?? 'LifeKhmer',
      tagline: json['tagline'] as String? ?? '',
      features: rawFeatures is List
          ? rawFeatures.map((e) => e.toString()).toList()
          : const [],
      callToAction: json['callToAction'] as String? ?? '',
    );
  }

  final String appName;
  final String tagline;
  final List<String> features;
  final String callToAction;
}

class HealthTip {
  const HealthTip({
    required this.id,
    required this.title,
    required this.titleKm,
    required this.description,
    required this.descriptionKm,
    required this.category,
  });

  factory HealthTip.fromJson(Map<String, dynamic> json) {
    return HealthTip(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      titleKm: json['titleKm'] as String? ?? '',
      description: json['description'] as String? ?? '',
      descriptionKm: json['descriptionKm'] as String? ?? '',
      category: json['category'] as String? ?? '',
    );
  }

  final String id;
  final String title;
  final String titleKm;
  final String description;
  final String descriptionKm;
  final String category;

  String localizedTitle(String languageCode) =>
      languageCode == 'km' && titleKm.isNotEmpty ? titleKm : title;

  String localizedDescription(String languageCode) =>
      languageCode == 'km' && descriptionKm.isNotEmpty
      ? descriptionKm
      : description;
}
