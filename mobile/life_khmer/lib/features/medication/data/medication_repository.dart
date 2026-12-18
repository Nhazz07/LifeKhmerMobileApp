import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/medication_models.dart';

class MedicationRepository {
  MedicationRepository(this._api);

  final ApiClient _api;

  Future<List<Medication>> listAll() async {
    final all = <Medication>[];
    var page = 0;
    while (page < 20) {
      final data = await _api.get(
        'medications',
        query: {'page': page, 'size': 100},
      );
      final result = PageResult.fromJson(data, Medication.fromJson);
      all.addAll(result.items);
      if (!result.hasNext) break;
      page++;
    }
    return all;
  }

  Future<List<Medication>> listActive() async {
    final data = await _api.get('medications/active');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => Medication.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<MedicationLog>> listLogs() async {
    final all = <MedicationLog>[];
    var page = 0;
    while (page < 10) {
      final data = await _api.get(
        'medications/logs',
        query: {'page': page, 'size': 100},
      );
      final result = PageResult.fromJson(data, MedicationLog.fromJson);
      all.addAll(result.items);
      if (!result.hasNext) break;
      page++;
    }
    return all;
  }

  Future<Medication> create({
    required String name,
    required String dosage,
    required String frequency,
    String? instructions,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    final data = await _api.post('medications', {
      'name': name.trim(),
      'dosage': dosage.trim(),
      'frequency': frequency.trim(),
      if (instructions != null && instructions.trim().isNotEmpty)
        'instructions': instructions.trim(),
      'startDate': formatApiDate(startDate),
      if (endDate != null) 'endDate': formatApiDate(endDate),
      'active': true,
    });
    return Medication.fromJson(_asMap(data));
  }

  Future<void> delete(String id) => _api.delete('medications/$id');

  Future<MedicationLog> recordLogTaken(Medication medication) async {
    final now = DateTime.now();
    final data = await _api.post('medications/logs', {
      'medicationId': medication.id,
      'scheduledTime': formatApiDateTime(now),
      'takenAt': formatApiDateTime(now),
      'status': 'TAKEN',
    });
    return MedicationLog.fromJson(_asMap(data));
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final medicationRepositoryProvider = Provider<MedicationRepository>((ref) {
  return MedicationRepository(ref.watch(apiClientProvider));
});

final medicationsProvider = FutureProvider.autoDispose<List<Medication>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) {
    throw StateError('Medications require an authenticated user');
  }
  return ref.watch(medicationRepositoryProvider).listAll();
});

final medicationLogsProvider = FutureProvider.autoDispose<List<MedicationLog>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) {
    throw StateError('Medication logs require an authenticated user');
  }
  return ref.watch(medicationRepositoryProvider).listLogs();
});
