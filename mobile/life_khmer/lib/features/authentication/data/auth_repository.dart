import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/providers.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/app_user.dart';

class AuthRepository {
  AuthRepository(this._api, this._tokenStorage, this._preferences);

  static const onboardingSeenKey = 'onboarding_seen';
  static const guestModeKey = 'guest_mode';
  static const cachedUserKey = 'cached_user_json';

  final ApiClient _api;
  final TokenStorage _tokenStorage;
  final SharedPreferences _preferences;

  bool get seenOnboarding => _preferences.getBool(onboardingSeenKey) ?? false;

  bool get persistedGuest => _preferences.getBool(guestModeKey) ?? false;

  Future<bool> hasStoredTokens() async {
    final access = await _tokenStorage.readAccessToken();
    final refresh = await _tokenStorage.readRefreshToken();
    return (access != null && access.isNotEmpty) ||
        (refresh != null && refresh.isNotEmpty);
  }

  Future<void> markOnboardingSeen() async {
    await _preferences.setBool(onboardingSeenKey, true);
  }

  Future<void> setGuestMode(bool guest) async {
    await _preferences.setBool(guestModeKey, guest);
    if (guest) {
      await _preferences.setBool(onboardingSeenKey, true);
    }
  }

  Future<AppUser> login(String email, String password) async {
    final data = await _api.post('auth/login', {
      'email': email.trim(),
      'password': password,
    });
    final map = _asMap(data);
    final access = map['accessToken'] as String;
    final refresh = map['refreshToken'] as String;
    await _tokenStorage.saveTokens(accessToken: access, refreshToken: refresh);

    final fallback = AppUser(
      id: map['userId'].toString(),
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? email.trim(),
      preferredLanguage: 'km',
    );

    try {
      final user = await fetchMe();
      await cacheUser(user);
      return user;
    } catch (_) {
      await cacheUser(fallback);
      return fallback;
    }
  }

  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
    String? dateOfBirth,
  }) async {
    final payload = <String, dynamic>{
      'fullName': fullName.trim(),
      'email': email.trim(),
      'password': password,
    };
    if (dateOfBirth != null && dateOfBirth.isNotEmpty) {
      payload['dateOfBirth'] = dateOfBirth;
    }
    await _api.post('auth/register', payload);
    return login(email, password);
  }

  Future<AppUser> fetchMe() async {
    final data = await _api.get('auth/me');
    final user = AppUser.fromJson(_asMap(data));
    await cacheUser(user);
    return user;
  }

  Future<void> forgotPassword(String email) async {
    await _api.post('auth/forgot-password', {'email': email.trim()});
  }

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    await _api.post('auth/reset-password', {
      'token': token.trim(),
      'newPassword': newPassword,
    });
  }

  Future<void> logout() async {
    final refresh = await _tokenStorage.readRefreshToken();
    if (refresh != null && refresh.isNotEmpty) {
      try {
        await _api.post('auth/logout', {'refreshToken': refresh});
      } catch (_) {
        // Local sign-out must still complete if the session already expired.
      }
    }
    await clearLocalSession();
  }

  Future<void> logoutAll() async {
    try {
      await _api.post('auth/logout-all');
    } catch (_) {
      // Always clear local session after sign-out request.
    }
    await clearLocalSession();
  }

  Future<void> clearLocalSession() async {
    await _tokenStorage.clear();
    await _preferences.remove(cachedUserKey);
    await _preferences.setBool(guestModeKey, false);
  }

  Future<void> cacheUser(AppUser user) async {
    await _preferences.setString(cachedUserKey, jsonEncode(user.toJson()));
  }

  Future<AppUser?> readCachedUser() async {
    final raw = _preferences.getString(cachedUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppUser.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppUser.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
    ref.watch(sharedPreferencesProvider),
  );
});
