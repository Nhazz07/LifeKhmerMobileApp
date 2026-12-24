class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.fullName,
    required this.relationship,
    this.dateOfBirth,
    this.gender,
    this.dailySugarLimitG = 30,
    this.createdAt,
    this.updatedAt,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    return FamilyMember(
      id: json['id'].toString(),
      fullName: json['fullName'] as String? ?? '',
      relationship: json['relationship'] as String? ?? '',
      dateOfBirth: _dateOnly(json['dateOfBirth']),
      gender: json['gender'] as String?,
      dailySugarLimitG: _toDouble(json['dailySugarLimitG']) ?? 30,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  final String id;
  final String fullName;
  final String relationship;
  final String? dateOfBirth;
  final String? gender;
  final double dailySugarLimitG;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static String? _dateOnly(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.isEmpty ? null : (text.length >= 10 ? text.substring(0, 10) : text);
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
