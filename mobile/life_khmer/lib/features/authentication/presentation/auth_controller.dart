import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/storage/providers.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_state.dart';

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    ref.read(apiClientProvider).onSessionExpired = handleSessionExpired;
    Future<void>.microtask(_restoreSession);
    return const AuthState.initializing();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);
  SharedPreferences get _preferences => ref.read(sharedPreferencesProvider);

  Future<void> _restoreSession() async {
    final repository = _repository;
    final seen = repository.seenOnboarding;
    final persistedGuest = repository.persistedGuest;

    if (!await repository.hasStoredTokens()) {
      if (!ref.mounted) return;
      state = AuthState(
        status: persistedGuest ? AuthStatus.guest : AuthStatus.unauthenticated,
        seenOnboarding: seen || persistedGuest,
      );
      return;
    }

    try {
      final user = await repository.fetchMe();
      if (!ref.mounted) return;
      await _preferences.setBool(AuthRepository.onboardingSeenKey, true);
      await _preferences.setBool(AuthRepository.guestModeKey, false);
      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
        seenOnboarding: true,
      );
    } catch (error) {
      final failure = ApiFailure.from(error);
      if (failure.kind == ApiFailureKind.unauthorized ||
          failure.kind == ApiFailureKind.forbidden) {
        await repository.clearLocalSession();
        if (!ref.mounted) return;
        state = AuthState(
          status: persistedGuest
              ? AuthStatus.guest
              : AuthStatus.unauthenticated,
          seenOnboarding: seen || persistedGuest,
        );
        return;
      }

      final cached = await repository.readCachedUser();
      if (!ref.mounted) return;
      if (cached != null) {
        state = AuthState(
          status: AuthStatus.authenticated,
          user: cached,
          seenOnboarding: true,
        );
      } else {
        state = AuthState(
          status: persistedGuest
              ? AuthStatus.guest
              : AuthStatus.unauthenticated,
          seenOnboarding: seen || persistedGuest,
        );
      }
    }
  }

  Future<void> markOnboardingSeen() async {
    await _repository.markOnboardingSeen();
    if (!ref.mounted) return;
    state = state.copyWith(seenOnboarding: true);
  }

  Future<void> continueAsGuest() async {
    await _repository.setGuestMode(true);
    if (!ref.mounted) return;
    state = const AuthState(status: AuthStatus.guest, seenOnboarding: true);
  }

  Future<void> login(String email, String password) async {
    final user = await _repository.login(email, password);
    await _setAuthenticated(user);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    String? dateOfBirth,
  }) async {
    final user = await _repository.register(
      fullName: fullName,
      email: email,
      password: password,
      dateOfBirth: dateOfBirth,
    );
    await _setAuthenticated(user);
  }

  Future<void> _setAuthenticated(AppUser user) async {
    await _preferences.setBool(AuthRepository.onboardingSeenKey, true);
    await _preferences.setBool(AuthRepository.guestModeKey, false);
    if (!ref.mounted) return;
    state = AuthState(
      status: AuthStatus.authenticated,
      user: user,
      seenOnboarding: true,
    );
  }

  Future<void> applyUpdatedUser(AppUser user) async {
    await _repository.cacheUser(user);
    if (!ref.mounted) return;
    state = state.copyWith(user: user, status: AuthStatus.authenticated);
  }

  Future<void> forgotPassword(String email) =>
      _repository.forgotPassword(email);

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) {
    return _repository.resetPassword(token: token, newPassword: newPassword);
  }

  Future<void> logout() async {
    await _repository.logout();
    await _clearPrivateState();
    if (!ref.mounted) return;
    await _preferences.setBool(AuthRepository.onboardingSeenKey, true);
    await _preferences.setBool(AuthRepository.guestModeKey, false);
    if (!ref.mounted) return;
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      seenOnboarding: true,
    );
  }

  Future<void> logoutAll() async {
    await _repository.logoutAll();
    await _clearPrivateState();
    if (!ref.mounted) return;
    await _preferences.setBool(AuthRepository.onboardingSeenKey, true);
    await _preferences.setBool(AuthRepository.guestModeKey, false);
    if (!ref.mounted) return;
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      seenOnboarding: true,
    );
  }

  Future<void> handleSessionExpired() async {
    final repository = _repository;
    await repository.clearLocalSession();
    await _clearPrivateState();
    if (!ref.mounted) return;
    final seen = repository.seenOnboarding;
    state = AuthState(status: AuthStatus.unauthenticated, seenOnboarding: seen);
  }

  Future<void> _clearPrivateState() async {
    try {
      await ref.read(appDatabaseProvider).clearPrivateCaches();
    } catch (_) {
      // Cache cleanup must not block sign out.
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
