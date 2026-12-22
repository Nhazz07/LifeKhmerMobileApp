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
  final bool isEstimate;
  final String disclaimer;
  final DateTime? createdAt;

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
