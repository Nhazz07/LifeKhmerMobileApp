import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/network/page_result.dart';
import '../../../core/storage/providers.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/nutrition_models.dart';

class FoodsResult {
  const FoodsResult({required this.foods, required this.fromCache});

  final List<Food> foods;
  final bool fromCache;
}

class NutritionRepository {
  NutritionRepository(this._api, this._database);

  final ApiClient _api;
  final AppDatabase _database;

  Future<FoodsResult> searchFoods(String query, {int page = 0}) async {
    final trimmed = query.trim();
    try {
      final data = await _api.get(
        'nutrition/foods',
        query: {
          if (trimmed.isNotEmpty) 'query': trimmed,
          'page': page,
          'size': 100,
        },
      );
      final result = PageResult.fromJson(data, Food.fromJson);
      if (trimmed.isEmpty && page == 0) {
        await _database.replaceCachedFoods(
          result.items
              .map((food) => (id: food.id, payload: jsonEncode(food.toJson())))
              .toList(),
        );
      }
      return FoodsResult(foods: result.items, fromCache: false);
    } catch (error) {
      final failure = ApiFailure.from(error);
      if (failure.kind == ApiFailureKind.unauthorized ||
          failure.kind == ApiFailureKind.forbidden) {
        rethrow;
      }
      final cached = await _readCachedFoods();
      if (cached.isNotEmpty) {
        final normalized = trimmed.toLowerCase();
        final filtered = normalized.isEmpty
            ? cached
            : cached
                  .where(
                    (food) =>
                        food.name.toLowerCase().contains(normalized) ||
                        (food.nameKm?.toLowerCase().contains(normalized) ??
                            false),
                  )
                  .toList();
        return FoodsResult(foods: filtered, fromCache: true);
      }
      rethrow;
    }
  }

  Future<Food> getFood(String id) async {
    try {
      final data = await _api.get('nutrition/foods/$id');
      return Food.fromJson(_asMap(data));
    } catch (error) {
      final cached = await _readCachedFoods();
      for (final food in cached) {
        if (food.id == id) return food;
      }
      rethrow;
    }
  }

  Future<List<Meal>> listMealsForDay(DateTime day) async {
    final date = formatApiDate(day);
    final data = await _api.get(
      'nutrition/meals',
      query: {'from': date, 'to': date, 'page': 0, 'size': 100},
    );
    return PageResult.fromJson(data, Meal.fromJson).items;
  }

  Future<NutritionSummary> getDailySummary(DateTime day) async {
    final data = await _api.get(
      'nutrition/summary',
      query: {'date': formatApiDate(day)},
    );
    return NutritionSummary.fromJson(_asMap(data));
  }

  Future<Meal> createMeal({
    required String foodId,
    required MealType mealType,
    required double portionGrams,
    required DateTime consumedAt,
    String? notes,
  }) async {
    final data = await _api.post('nutrition/meals', {
      'foodId': foodId,
      'mealType': mealType.apiValue,
      'portionGrams': portionGrams,
      'consumedAt': formatApiDateTime(consumedAt),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    return Meal.fromJson(_asMap(data));
  }

  Future<Meal> createCustomMeal({
    required String foodName,
    required MealType mealType,
    required double sugar,
    required DateTime consumedAt,
    double portionGrams = 100,
    double calories = 0,
    double protein = 0,
    double carbohydrates = 0,
    double fat = 0,
    double fiber = 0,
    String? notes,
  }) async {
    final data = await _api.post('nutrition/meals/custom', {
      'foodName': foodName.trim(),
      'mealType': mealType.apiValue,
      'portionGrams': portionGrams,
      'consumedAt': formatApiDateTime(consumedAt),
      'calories': calories,
      'protein': protein,
      'carbohydrates': carbohydrates,
      'fat': fat,
      'sugar': sugar,
      'fiber': fiber,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    return Meal.fromJson(_asMap(data));
  }

  Future<void> deleteMeal(String id) => _api.delete('nutrition/meals/$id');

  Future<List<Food>> _readCachedFoods() async {
    final rows = await _database.getCachedFoods();
    final foods = <Food>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row.payload);
        if (decoded is Map) {
          foods.add(Food.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        // Ignore malformed cached entries.
      }
    }
    return foods;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepository(
    ref.watch(apiClientProvider),
    ref.watch(appDatabaseProvider),
  );
});

final foodSearchProvider = FutureProvider.autoDispose
    .family<FoodsResult, String>((ref, query) async {
      return ref.watch(nutritionRepositoryProvider).searchFoods(query);
    });

final foodDetailProvider = FutureProvider.autoDispose.family<Food, String>((
  ref,
  id,
) async {
  return ref.watch(nutritionRepositoryProvider).getFood(id);
});

final dailyMealsProvider = FutureProvider.autoDispose
    .family<List<Meal>, DateTime>((ref, day) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.isAuthenticated) {
        throw StateError('Meal diary requires an authenticated user');
      }
      return ref.watch(nutritionRepositoryProvider).listMealsForDay(day);
    });

final dailyNutritionSummaryProvider = FutureProvider.autoDispose
    .family<NutritionSummary, DateTime>((ref, day) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.isAuthenticated) {
        throw StateError('Nutrition summary requires an authenticated user');
      }
      return ref.watch(nutritionRepositoryProvider).getDailySummary(day);
    });
