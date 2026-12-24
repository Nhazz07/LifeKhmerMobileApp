import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/family_member.dart';

class FamilyRepository {
  FamilyRepository(this._api);

  final ApiClient _api;

  Future<List<FamilyMember>> list() async {
    final data = await _api.get('family-members');
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((entry) => FamilyMember.fromJson(Map<String, dynamic>.from(entry)))
        .toList();
  }

  Future<FamilyMember> get(String id) async {
    final data = await _api.get('family-members/$id');
    return FamilyMember.fromJson(_asMap(data));
  }

  Future<FamilyMember> create({
    required String fullName,
    required String relationship,
    String? dateOfBirth,
    String? gender,
    double? dailySugarLimitG,
  }) async {
    final data = await _api.post('family-members', {
      'fullName': fullName.trim(),
      'relationship': relationship.trim(),
      if (dateOfBirth != null && dateOfBirth.isNotEmpty)
        'dateOfBirth': dateOfBirth,
      if (gender != null && gender.trim().isNotEmpty) 'gender': gender.trim(),
      'dailySugarLimitG': ?dailySugarLimitG,
    });
    return FamilyMember.fromJson(_asMap(data));
  }

  Future<FamilyMember> update({
    required String id,
    required String fullName,
    required String relationship,
    String? dateOfBirth,
    String? gender,
    double? dailySugarLimitG,
  }) async {
    final data = await _api.put('family-members/$id', {
      'fullName': fullName.trim(),
      'relationship': relationship.trim(),
      if (dateOfBirth != null && dateOfBirth.isNotEmpty)
        'dateOfBirth': dateOfBirth,
      if (gender != null && gender.trim().isNotEmpty) 'gender': gender.trim(),
      'dailySugarLimitG': ?dailySugarLimitG,
    });
    return FamilyMember.fromJson(_asMap(data));
  }

  Future<void> delete(String id) => _api.delete('family-members/$id');

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  return FamilyRepository(ref.watch(apiClientProvider));
});

final familyMembersProvider =
    FutureProvider.autoDispose<List<FamilyMember>>((ref) async {
      final auth = ref.watch(authControllerProvider);
      if (!auth.isAuthenticated) {
        throw StateError('Family members require an authenticated user');
      }
      return ref.watch(familyRepositoryProvider).list();
    });

final familyMemberProvider = FutureProvider.autoDispose.family<FamilyMember, String>((
  ref,
  id,
) async {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isAuthenticated) {
    throw StateError('Family member requires an authenticated user');
  }
  return ref.watch(familyRepositoryProvider).get(id);
});

String? familyDateApiValue(DateTime? value) =>
    value == null ? null : formatApiDate(value);
