import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthGateService {
  String? _pendingLocation;

  String? get pendingLocation => _pendingLocation;

  void request(String location) {
    _pendingLocation = location;
  }

  String? consume() {
    final value = _pendingLocation;
    _pendingLocation = null;
    return value;
  }

  void clear() {
    _pendingLocation = null;
  }
}

final authGateServiceProvider = Provider<AuthGateService>((ref) {
  return AuthGateService();
});
