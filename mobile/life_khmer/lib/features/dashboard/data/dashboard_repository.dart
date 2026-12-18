import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/storage/providers.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/dashboard_models.dart';

class DashboardRepository {
  DashboardRepository(this._api, this._database);

  final ApiClient _api;
  final AppDatabase _database;

  Future<DashboardSummary> getSummary(String userId) async {
    try {
      final data = await _api.get('dashboard/summary');
      final map = _asMap(data);
      final summary = DashboardSummary.fromJson(map);
      await _database.putCachedDashboard(userId, jsonEncode(map));
      return summary;
    } catch (error) {
      final failure = ApiFailure.from(error);
      if (failure.kind == ApiFailureKind.unauthorized ||
          failure.kind == ApiFailureKind.forbidden) {
        rethrow;
      }
      final cached = await _database.getCachedDashboard(userId);
      if (cached != null && cached.payload.isNotEmpty) {
        final decoded = jsonDecode(cached.payload);
        if (decoded is Map) {
          return DashboardSummary.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
      rethrow;
    }
  }

  Future<GuestDashboardInfo> getGuestInfo() async {
    final data = await _api.get('dashboard/guest-info');
    return GuestDashboardInfo.fromJson(_asMap(data));
  }

  Future<List<HealthTip>> getHealthTips() async {
    final data = await _api.get('public/health-tips');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((entry) => HealthTip.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(
    ref.watch(apiClientProvider),
    ref.watch(appDatabaseProvider),
  );
});

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  final user = auth.user;
  if (!auth.isAuthenticated || user == null) {
    throw StateError('Dashboard summary requires an authenticated user');
  }
  return ref.watch(dashboardRepositoryProvider).getSummary(user.id);
});

final guestDashboardInfoProvider =
    FutureProvider.autoDispose<GuestDashboardInfo>((ref) async {
      return ref.watch(dashboardRepositoryProvider).getGuestInfo();
    });

final healthTipsProvider = FutureProvider.autoDispose<List<HealthTip>>((
  ref,
) async {
  return ref.watch(dashboardRepositoryProvider).getHealthTips();
});
