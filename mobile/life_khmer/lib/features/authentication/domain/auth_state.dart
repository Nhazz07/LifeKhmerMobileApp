import 'app_user.dart';

enum AuthStatus { initializing, guest, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.seenOnboarding = false,
  });

  const AuthState.initializing()
    : status = AuthStatus.initializing,
      user = null,
      seenOnboarding = false;

  final AuthStatus status;
  final AppUser? user;
  final bool seenOnboarding;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isGuest => status == AuthStatus.guest;
  bool get isInitializing => status == AuthStatus.initializing;

  AuthState copyWith({
    AuthStatus? status,
    AppUser? user,
    bool? seenOnboarding,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      seenOnboarding: seenOnboarding ?? this.seenOnboarding,
    );
  }
}
