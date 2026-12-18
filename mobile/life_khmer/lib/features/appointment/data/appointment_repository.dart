import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/page_result.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/appointment_models.dart';

class AppointmentRepository {
  AppointmentRepository(this._api);

  final ApiClient _api;

  Future<List<Appointment>> listAll() async {
    final all = <Appointment>[];
    var page = 0;
    while (page < 20) {
      final data = await _api.get(
        'appointments',
        query: {'page': page, 'size': 100},
      );
      final result = PageResult.fromJson(data, Appointment.fromJson);
      all.addAll(result.items);
      if (!result.hasNext) break;
      page++;
    }
    return all;
  }

  Future<Appointment> create({
    required String doctorName,
    required String healthcareFacility,
    required DateTime appointmentTime,
    required String purpose,
    String? notes,
    required int reminderMinutesBefore,
  }) async {
    final data = await _api.post('appointments', {
      'doctorName': doctorName.trim(),
      'healthcareFacility': healthcareFacility.trim(),
      'appointmentTime': formatApiDateTime(appointmentTime),
      'purpose': purpose.trim(),
      'status': 'SCHEDULED',
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'reminderMinutesBefore': reminderMinutesBefore,
    });
    return Appointment.fromJson(_asMap(data));
  }

  Future<void> cancel(String id) => _api.patch('appointments/$id/cancel');

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final appointmentRepositoryProvider = Provider<AppointmentRepository>((ref) {
  return AppointmentRepository(ref.watch(apiClientProvider));
});

final appointmentsProvider = FutureProvider.autoDispose<List<Appointment>>((
  ref,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) {
    throw StateError('Appointments require an authenticated user');
  }
  return ref.watch(appointmentRepositoryProvider).listAll();
});
