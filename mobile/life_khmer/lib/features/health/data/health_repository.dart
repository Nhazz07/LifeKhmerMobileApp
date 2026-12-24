import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/health_measurement.dart';

class HealthRepository {
  HealthRepository(this._api);

  final ApiClient _api;

  Future<List<HealthMeasurement>> list({
    MeasurementType? type,
    String? familyMemberId,
  }) async {
    final all = <HealthMeasurement>[];
    var page = 0;
    while (page < 20) {
      final data = await _api.get(
        'health/measurements',
        query: {
          'page': page,
          'size': 100,
          'type': ?type?.apiValue,
          'familyMemberId': ?familyMemberId,
        },
      );
      final result = PageResult.fromJson(data, HealthMeasurement.fromJson);
      all.addAll(result.items);
      if (!result.hasNext) break;
      page++;
    }
    return all;
  }

  Future<HealthMeasurement> create({
    required MeasurementType type,
    required double value,
    double? secondaryValue,
    required DateTime recordedAt,
    String? notes,
    String? familyMemberId,
  }) async {
    final data = await _api.post('health/measurements', {
      'measurementType': type.apiValue,
      'value': value,
      'secondaryValue': ?secondaryValue,
      'unit': type.defaultUnit,
      'recordedAt': formatApiDateTime(recordedAt),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'familyMemberId': ?familyMemberId,
    });
    return HealthMeasurement.fromJson(_asMap(data));
  }

  Future<void> delete(String id) => _api.delete('health/measurements/$id');

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return HealthRepository(ref.watch(apiClientProvider));
});

final healthMeasurementsProvider =
    FutureProvider.autoDispose<List<HealthMeasurement>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.isAuthenticated) {
        throw StateError('Health measurements require an authenticated user');
      }
      return ref.watch(healthRepositoryProvider).list();
    });

final healthMeasurementsByTypeProvider = FutureProvider.autoDispose
    .family<List<HealthMeasurement>, MeasurementType>((ref, type) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.isAuthenticated) {
        throw StateError('Health measurements require an authenticated user');
      }
      return ref.watch(healthRepositoryProvider).list(type: type);
    });

final familyMemberMeasurementsProvider = FutureProvider.autoDispose
    .family<List<HealthMeasurement>, String>((ref, familyMemberId) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.isAuthenticated) {
        throw StateError('Family health measurements require an authenticated user');
      }
      return ref
          .watch(healthRepositoryProvider)
          .list(familyMemberId: familyMemberId);
    });
