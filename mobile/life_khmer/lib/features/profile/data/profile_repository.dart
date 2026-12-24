import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/formatters.dart';
import '../../authentication/domain/app_user.dart';
import '../../authentication/presentation/auth_controller.dart';

class ProfileRepository {
  ProfileRepository(this._api);

  final ApiClient _api;

  Future<AppUser> getProfile() async {
    final data = await _api.get('accounts/me');
    return AppUser.fromJson(_asMap(data));
  }

  Future<AppUser> updateProfile({
    required AppUser current,
    required String fullName,
    required String preferredLanguage,
    String? dateOfBirth,
    String? gender,
    double? heightCm,
    double? weightKg,
    double? dailySugarLimitG,
  }) async {
    final data = await _api.put('accounts/me', {
      'fullName': fullName.trim(),
      if (dateOfBirth != null && dateOfBirth.isNotEmpty)
        'dateOfBirth': dateOfBirth,
      if (gender != null && gender.trim().isNotEmpty) 'gender': gender.trim(),
      'heightCm': ?heightCm,
      'weightKg': ?weightKg,
      'dailySugarLimitG': ?dailySugarLimitG,
      'preferredLanguage': preferredLanguage,
    });
    final updated = AppUser.fromJson(_asMap(data));
    return updated.copyWith(email: current.email);
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(apiClientProvider));
});

final profileProvider = FutureProvider.autoDispose<AppUser>((ref) async {
  final auth = ref.watch(authControllerProvider);
  final cachedUser = auth.user;
  if (!auth.isAuthenticated || cachedUser == null) {
    throw StateError('Profile requires an authenticated user');
  }
  try {
    final fresh = await ref.watch(profileRepositoryProvider).getProfile();
    return fresh.copyWith(email: cachedUser.email);
  } catch (_) {
    return cachedUser;
  }
});

String? profileDateApiValue(DateTime? value) =>
    value == null ? null : formatApiDate(value);
