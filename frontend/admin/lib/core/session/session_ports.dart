import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SessionStore {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<String?> readRole();

  Future<void> writeRole(String role);

  Future<void> clear();
}

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore();

  String? _token;
  String? _role;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }

  @override
  Future<String?> readRole() async => _role;

  @override
  Future<void> writeRole(String role) async {
    _role = role;
  }

  @override
  Future<void> clear() async {
    _token = null;
    _role = null;
  }
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({required this.storage});

  final FlutterSecureStorage storage;

  static const _tokenKey = 'nutrition_platform_access_token';
  static const _roleKey = 'nutrition_platform_account_role';

  @override
  Future<String?> readToken() => storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      storage.write(key: _tokenKey, value: token);

  @override
  Future<String?> readRole() => storage.read(key: _roleKey);

  @override
  Future<void> writeRole(String role) =>
      storage.write(key: _roleKey, value: role);

  @override
  Future<void> clear() async {
    await storage.delete(key: _tokenKey);
    await storage.delete(key: _roleKey);
  }
}
