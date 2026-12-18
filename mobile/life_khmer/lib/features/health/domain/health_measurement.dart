enum MeasurementType {
  weight,
  height,
  temperature,
  bloodPressure,
  heartRate,
  other;

  String get apiValue => switch (this) {
    MeasurementType.weight => 'WEIGHT',
    MeasurementType.height => 'HEIGHT',
    MeasurementType.temperature => 'TEMPERATURE',
    MeasurementType.bloodPressure => 'BLOOD_PRESSURE',
    MeasurementType.heartRate => 'HEART_RATE',
    MeasurementType.other => 'OTHER',
  };

  String get defaultUnit => switch (this) {
    MeasurementType.weight => 'kg',
    MeasurementType.height => 'cm',
    MeasurementType.temperature => '°C',
    MeasurementType.bloodPressure => 'mmHg',
    MeasurementType.heartRate => 'bpm',
    MeasurementType.other => '',
  };

  bool get needsSecondary => this == MeasurementType.bloodPressure;

  static MeasurementType fromApi(String? value) {
    return switch (value) {
      'WEIGHT' => MeasurementType.weight,
      'HEIGHT' => MeasurementType.height,
      'TEMPERATURE' => MeasurementType.temperature,
      'BLOOD_PRESSURE' => MeasurementType.bloodPressure,
      'HEART_RATE' => MeasurementType.heartRate,
      _ => MeasurementType.other,
    };
  }
}

class HealthMeasurement {
  const HealthMeasurement({
    required this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.recordedAt,
    this.secondaryValue,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory HealthMeasurement.fromJson(Map<String, dynamic> json) {
    final type = MeasurementType.fromApi(json['measurementType'] as String?);
    return HealthMeasurement(
      id: json['id'].toString(),
      type: type,
      value: (json['value'] as num).toDouble(),
      secondaryValue: (json['secondaryValue'] as num?)?.toDouble(),
      unit: json['unit'] as String? ?? type.defaultUnit,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      notes: json['notes'] as String?,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  final String id;
  final MeasurementType type;
  final double value;
  final double? secondaryValue;
  final String unit;
  final DateTime recordedAt;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}
