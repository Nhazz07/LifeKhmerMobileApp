class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.preferredLanguage,
    this.email,
    this.dateOfBirth,
    this.gender,
    this.heightCm,
    this.weightKg,
    this.profileImageKey,
    this.status = 'ACTIVE',
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final rawId = json['userId'] ?? json['id'];
    return AppUser(
      id: rawId is String ? rawId : '$rawId',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String?,
      dateOfBirth: _dateOnly(json['dateOfBirth']),
      gender: json['gender'] as String?,
      heightCm: _toDouble(json['heightCm']),
      weightKg: _toDouble(json['weightKg']),
      preferredLanguage: json['preferredLanguage'] as String? ?? 'km',
      profileImageKey: json['profileImageKey'] as String?,
      status: json['status'] as String? ?? 'ACTIVE',
    );
  }

  final String id;
  final String fullName;
  final String? email;
  final String? dateOfBirth;
  final String? gender;
  final double? heightCm;
  final double? weightKg;
  final String preferredLanguage;
  final String? profileImageKey;
  final String status;

  Map<String, dynamic> toJson() => {
    'userId': id,
    'fullName': fullName,
    'email': email,
    'dateOfBirth': dateOfBirth,
    'gender': gender,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'preferredLanguage': preferredLanguage,
    'profileImageKey': profileImageKey,
    'status': status,
  };

  AppUser copyWith({
    String? fullName,
    String? email,
    String? dateOfBirth,
    String? gender,
    double? heightCm,
    double? weightKg,
    String? preferredLanguage,
    String? profileImageKey,
    String? status,
    bool clearDateOfBirth = false,
  }) {
    return AppUser(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      profileImageKey: profileImageKey ?? this.profileImageKey,
      status: status ?? this.status,
    );
  }

  static String? _dateOnly(dynamic value) {
    if (value == null) return null;
    final text = value.toString();
    return text.length >= 10 ? text.substring(0, 10) : text;
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
