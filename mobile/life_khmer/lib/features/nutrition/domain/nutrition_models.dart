class Food {
  const Food({
    required this.id,
    required this.name,
    this.nameKm,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbohydratesPer100g,
    required this.fatPer100g,
    required this.sugarPer100g,
    required this.fiberPer100g,
  });

  factory Food.fromJson(Map<String, dynamic> json) => Food(
    id: json['id'].toString(),
    name: json['name'] as String? ?? '',
    nameKm: json['nameKm'] as String?,
    caloriesPer100g: _toDouble(json['caloriesPer100g']),
    proteinPer100g: _toDouble(json['proteinPer100g']),
    carbohydratesPer100g: _toDouble(json['carbohydratesPer100g']),
    fatPer100g: _toDouble(json['fatPer100g']),
    sugarPer100g: _toDouble(json['sugarPer100g']),
    fiberPer100g: _toDouble(json['fiberPer100g']),
  );

  final String id;
  final String name;
  final String? nameKm;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbohydratesPer100g;
  final double fatPer100g;
  final double sugarPer100g;
  final double fiberPer100g;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (nameKm != null) 'nameKm': nameKm,
    'caloriesPer100g': caloriesPer100g,
    'proteinPer100g': proteinPer100g,
    'carbohydratesPer100g': carbohydratesPer100g,
    'fatPer100g': fatPer100g,
    'sugarPer100g': sugarPer100g,
    'fiberPer100g': fiberPer100g,
  };

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

enum MealType {
  breakfast,
  lunch,
  dinner,
  snack;

  String get apiValue => switch (this) {
    MealType.breakfast => 'BREAKFAST',
    MealType.lunch => 'LUNCH',
    MealType.dinner => 'DINNER',
    MealType.snack => 'SNACK',
  };

  static MealType fromApi(String? value) {
    return switch (value) {
      'BREAKFAST' => MealType.breakfast,
      'LUNCH' => MealType.lunch,
      'DINNER' => MealType.dinner,
      _ => MealType.snack,
    };
  }
}

class Meal {
  const Meal({
    required this.id,
    required this.mealType,
    required this.foodName,
    required this.portionGrams,
    required this.calories,
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    required this.sugar,
    required this.fiber,
    required this.consumedAt,
    this.notes,
  });

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
    id: json['id'].toString(),
    mealType: MealType.fromApi(json['mealType'] as String?),
    foodName: json['foodName'] as String? ?? '',
    portionGrams: _toDouble(json['portionGrams']),
    calories: _toDouble(json['calories']),
    protein: _toDouble(json['protein']),
    carbohydrates: _toDouble(json['carbohydrates']),
    fat: _toDouble(json['fat']),
    sugar: _toDouble(json['sugar']),
    fiber: _toDouble(json['fiber']),
    consumedAt: DateTime.parse(json['consumedAt'] as String),
    notes: json['notes'] as String?,
  );

  final String id;
  final MealType mealType;
  final String foodName;
  final double portionGrams;
  final double calories;
  final double protein;
  final double carbohydrates;
  final double fat;
  final double sugar;
  final double fiber;
  final DateTime consumedAt;
  final String? notes;

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}

class NutritionSummary {
  const NutritionSummary({
    required this.date,
    required this.calories,
    required this.protein,
    required this.carbohydrates,
    required this.fat,
    required this.sugar,
    required this.fiber,
    this.dailySugarLimitG = 30,
  });

  factory NutritionSummary.fromJson(Map<String, dynamic> json) {
    return NutritionSummary(
      date: json['date'] as String?,
      calories: _toDouble(json['calories']),
      protein: _toDouble(json['protein']),
      carbohydrates: _toDouble(json['carbohydrates']),
      fat: _toDouble(json['fat']),
      sugar: _toDouble(json['sugar']),
      fiber: _toDouble(json['fiber']),
      dailySugarLimitG:
          _toDouble(json['dailySugarLimitG'] ?? json['sugarLimitG']) > 0
          ? _toDouble(json['dailySugarLimitG'] ?? json['sugarLimitG'])
          : 30,
    );
  }

  static const empty = NutritionSummary(
    date: null,
    calories: 0,
    protein: 0,
    carbohydrates: 0,
    fat: 0,
    sugar: 0,
    fiber: 0,
    dailySugarLimitG: 30,
  );

  final String? date;
  final double calories;
  final double protein;
  final double carbohydrates;
  final double fat;
  final double sugar;
  final double fiber;
  final double dailySugarLimitG;

  double get sugarRemaining => dailySugarLimitG - sugar;
  bool get isSugarOverLimit => sugar > dailySugarLimitG;

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
