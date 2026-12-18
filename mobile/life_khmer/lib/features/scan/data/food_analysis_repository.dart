import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../nutrition/domain/nutrition_models.dart';
import '../domain/food_analysis.dart';

class FoodAnalysisRepository {
  FoodAnalysisRepository(this._api);

  final ApiClient _api;

  Future<FoodAnalysis> analyze({
    required List<int> bytes,
    required String filename,
    required String mimeType,
  }) async {
    final mediaType = switch (mimeType.toLowerCase()) {
      'image/png' => DioMediaType('image', 'png'),
      'image/webp' => DioMediaType('image', 'webp'),
      _ => DioMediaType('image', 'jpeg'),
    };
    final form = FormData.fromMap({
      'image': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: mediaType,
      ),
    });
    final data = await _api.postMultipart('food-analysis/analyze', form);
    return FoodAnalysis.fromJson(_asMap(data));
  }

  Future<Meal> confirm({
    required String analysisId,
    required MealType mealType,
    required double portionGrams,
    required DateTime consumedAt,
    String? customFoodName,
    String? notes,
  }) async {
    final data = await _api.post('food-analysis/$analysisId/confirm', {
      'mealType': mealType.apiValue,
      if (customFoodName != null && customFoodName.trim().isNotEmpty)
        'customFoodName': customFoodName.trim(),
      'portionGrams': portionGrams,
      'consumedAt': formatApiDateTime(consumedAt),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    return Meal.fromJson(_asMap(data));
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final foodAnalysisRepositoryProvider = Provider<FoodAnalysisRepository>((ref) {
  return FoodAnalysisRepository(ref.watch(apiClientProvider));
});
