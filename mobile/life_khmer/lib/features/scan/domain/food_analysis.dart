class FoodAnalysis {
  const FoodAnalysis({
    required this.id,
    required this.detectedFoodName,
    required this.confidence,
    required this.status,
    required this.estimatedCalories,
    required this.estimatedProtein,
    required this.estimatedCarbohydrates,
    required this.estimatedSugar,
    required this.estimatedFat,
    required this.suggestedPortionGrams,
    required this.isEstimate,
    required this.disclaimer,
    this.vitamins = const [],
    this.recommendation = 'MODERATE',
    this.recommendationReason = '',
    this.imageUrl,
    this.createdAt,
  });

  factory FoodAnalysis.fromJson(Map<String, dynamic> json) {
    return FoodAnalysis(
      id: json['id'].toString(),
      imageUrl: json['imageUrl'] as String?,
      detectedFoodName: json['detectedFoodName'] as String? ?? '',
      confidence: _toDouble(json['confidence']),
      status: json['status'] as String? ?? 'COMPLETED',
      estimatedCalories: _toDouble(json['estimatedCalories']),
      estimatedProtein: _toDouble(json['estimatedProtein']),
      estimatedCarbohydrates: _toDouble(json['estimatedCarbohydrates']),
      estimatedSugar: _toDouble(json['estimatedSugar']),
      estimatedFat: _toDouble(json['estimatedFat']),
      suggestedPortionGrams: _toDouble(json['suggestedPortionGrams']),
      vitamins: _parseVitamins(json['vitamins']),
      recommendation:
          (json['recommendation'] as String?)?.toUpperCase() ?? 'MODERATE',
      recommendationReason:
          json['recommendationReason'] as String? ?? '',
      isEstimate: json['isEstimate'] as bool? ?? true,
      disclaimer: json['disclaimer'] as String? ?? '',
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.tryParse(json['createdAt'] as String),
    );
  }

  final String id;
  final String? imageUrl;
  final String detectedFoodName;
  final double confidence;
  final String status;
  final double estimatedCalories;
  final double estimatedProtein;
  final double estimatedCarbohydrates;
  final double estimatedSugar;
  final double estimatedFat;
  final double suggestedPortionGrams;
  final List<VitaminInfo> vitamins;
  final String recommendation;
  final String recommendationReason;
  final bool isEstimate;
  final String disclaimer;
  final DateTime? createdAt;

  static List<VitaminInfo> _parseVitamins(dynamic value) {
    if (value is! List) return const [];
    final vitamins = <VitaminInfo>[];
    for (final entry in value) {
      if (entry is Map) {
        final vitamin = VitaminInfo.fromJson(Map<String, dynamic>.from(entry));
        if (vitamin.name.isNotEmpty) vitamins.add(vitamin);
      } else if (entry is String && entry.trim().isNotEmpty) {
        vitamins.add(VitaminInfo(name: entry.trim()));
      }
    }
    return vitamins;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

class VitaminInfo {
  const VitaminInfo({
    required this.name,
    this.amount = '',
    this.unit = '',
    this.dailyValuePercent,
  });

  factory VitaminInfo.fromJson(Map<String, dynamic> json) {
    final rawName = json['name'] ?? json['vitamin'] ?? json['nutrient'];
    final rawAmount = json['amount'] ?? json['quantity'] ?? json['value'];
    final rawDv =
        json['dailyValuePercent'] ??
        json['percentDailyValue'] ??
        json['dvPercent'];
    return VitaminInfo(
      name: rawName?.toString().trim() ?? '',
      amount: rawAmount?.toString().trim() ?? '',
      unit: json['unit']?.toString().trim() ?? '',
      dailyValuePercent: rawDv is num
          ? rawDv.toDouble()
          : double.tryParse(rawDv?.toString() ?? ''),
    );
  }

  final String name;
  final String amount;
  final String unit;
  final double? dailyValuePercent;

  String get amountLabel {
    if (amount.isEmpty) return '';
    return unit.isEmpty ? amount : '$amount $unit';
  }
}
