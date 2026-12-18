class Appointment {
  const Appointment({
    required this.id,
    required this.doctorName,
    required this.healthcareFacility,
    required this.appointmentTime,
    required this.purpose,
    required this.status,
    required this.reminderMinutesBefore,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'].toString(),
      doctorName: json['doctorName'] as String? ?? '',
      healthcareFacility: json['healthcareFacility'] as String? ?? '',
      appointmentTime: DateTime.parse(json['appointmentTime'] as String),
      purpose: json['purpose'] as String? ?? '',
      status: json['status'] as String? ?? 'SCHEDULED',
      notes: json['notes'] as String?,
      reminderMinutesBefore:
          (json['reminderMinutesBefore'] as num?)?.toInt() ?? 30,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  final String id;
  final String doctorName;
  final String healthcareFacility;
  final DateTime appointmentTime;
  final String purpose;
  final String status;
  final String? notes;
  final int reminderMinutesBefore;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}
