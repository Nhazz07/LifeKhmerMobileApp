import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/symptom_record.dart';

class SymptomRepository {
  SymptomRepository(this._api);

  final ApiClient _api;

  Future<List<SymptomRecord>> listAll() async {
    final all = <SymptomRecord>[];
    var page = 0;
    while (page < 20) {
      final data = await _api.get(
        'symptoms',
        query: {'page': page, 'size': 100},
      );
      final result = PageResult.fromJson(data, SymptomRecord.fromJson);
      all.addAll(result.items);
      if (!result.hasNext) break;
      page++;
    }
    return all;
  }

  Future<SymptomRecord> create({
    required String symptomName,
    required int severity,
    required DateTime recordedAt,
    String? notes,
  }) async {
    final data = await _api.post('symptoms', {
      'symptomName': symptomName.trim(),
      'severity': severity,
      'recordedAt': formatApiDateTime(recordedAt),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    return SymptomRecord.fromJson(_asMap(data));
  }

  Future<void> delete(String id) => _api.delete('symptoms/$id');

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final symptomRepositoryProvider = Provider<SymptomRepository>((ref) {
  return SymptomRepository(ref.watch(apiClientProvider));
});

final symptomsProvider = FutureProvider.autoDispose<List<SymptomRecord>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) {
    throw StateError('Symptoms require an authenticated user');
  }
  return ref.watch(symptomRepositoryProvider).listAll();
});
