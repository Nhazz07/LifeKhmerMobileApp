import '../../features/appointment/domain/appointment_models.dart';
import '../../features/health/domain/health_measurement.dart';
import '../../features/medication/domain/medication_models.dart';
import '../../features/nutrition/domain/nutrition_models.dart';
import '../../localization/generated/app_localizations.dart';

extension DomainLabels on AppLocalizations {
  String measurementTypeName(MeasurementType type) => switch (type) {
    MeasurementType.weight => healthTypeWeight,
    MeasurementType.height => healthTypeHeight,
    MeasurementType.bloodPressure => healthTypeBloodPressure,
    MeasurementType.heartRate => healthTypeHeartRate,
    MeasurementType.temperature => healthTypeTemperature,
    MeasurementType.other => healthTypeOther,
  };

  String mealTypeName(MealType type) => switch (type) {
    MealType.breakfast => nutritionBreakfast,
    MealType.lunch => nutritionLunch,
    MealType.dinner => nutritionDinner,
    MealType.snack => nutritionSnack,
  };

  String appointmentStatusName(String status) {
    return switch (status.toUpperCase()) {
      'CANCELLED' => apptStatusCancelled,
      'COMPLETED' => apptStatusCompleted,
      _ => apptStatusScheduled,
    };
  }

  String medicationLogStatusName(String status) {
    return switch (status.toUpperCase()) {
      'MISSED' => medStatusMissed,
      'SKIPPED' => medStatusSkipped,
      _ => medStatusTaken,
    };
  }

  String medicationActiveLabel(Medication medication) =>
      medication.active ? medActiveBadge : medInactiveBadge;
}

extension AppointmentDisplay on Appointment {
  bool get isCancelled => status.toUpperCase() == 'CANCELLED';
  bool get isCompleted => status.toUpperCase() == 'COMPLETED';
}
