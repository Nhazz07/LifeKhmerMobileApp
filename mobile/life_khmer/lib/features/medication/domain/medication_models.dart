class Medication {
  const Medication({
    required this.id,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.active,
    this.instructions,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.updatedAt,
  });

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      id: json['id'].toString(),
      name: json['name'] as String? ?? '',
      dosage: json['dosage'] as String? ?? '',
      frequency: json['frequency'] as String? ?? '',
      instructions: json['instructions'] as String?,
      startDate: json['startDate'] as String?,
      endDate: json['endDate'] as String?,
      active: json['active'] as bool? ?? true,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  final String id;
  final String name;
  final String dosage;
  final String frequency;
  final String? instructions;
  final String? startDate;
  final String? endDate;
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}

class MedicationLog {
  const MedicationLog({
    required this.id,
    required this.medicationId,
    required this.scheduledTime,
    required this.status,
    this.medicationName,
    this.takenAt,
    this.notes,
    this.createdAt,
  });

  factory MedicationLog.fromJson(Map<String, dynamic> json) {
    return MedicationLog(
      id: json['id'].toString(),
      medicationId: json['medicationId'].toString(),
      medicationName: json['medicationName'] as String?,
      scheduledTime: DateTime.parse(json['scheduledTime'] as String),
      takenAt: json['takenAt'] == null
          ? null
          : DateTime.tryParse(json['takenAt'] as String),
      status: json['status'] as String? ?? '',
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'] as String),
    );
  }

  final String id;
  final String medicationId;
  final String? medicationName;
  final DateTime scheduledTime;
  final DateTime? takenAt;
  final String status;
  final String? notes;
  final DateTime? createdAt;
}
