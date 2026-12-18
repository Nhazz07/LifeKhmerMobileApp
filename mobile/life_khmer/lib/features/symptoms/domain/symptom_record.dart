class SymptomRecord {
  const SymptomRecord({
    required this.id,
    required this.symptomName,
    required this.severity,
    required this.recordedAt,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  factory SymptomRecord.fromJson(Map<String, dynamic> json) {
    return SymptomRecord(
      id: json['id'].toString(),
      symptomName: json['symptomName'] as String? ?? '',
      severity: (json['severity'] as num?)?.toInt() ?? 1,
      notes: json['notes'] as String?,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  final String id;
  final String symptomName;
  final int severity;
  final String? notes;
  final DateTime recordedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }
}
