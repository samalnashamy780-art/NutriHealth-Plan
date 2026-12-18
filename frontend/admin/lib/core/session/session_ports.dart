import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SessionStore {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<void> clear();
}

class InMemorySessionStore implements SessionStore {
  InMemorySessionStore();

  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clear() async {
    _token = null;
  }
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({required this.storage});

  final FlutterSecureStorage storage;

  static const _tokenKey = 'nutrition_platform_access_token';

  @override
  Future<String?> readToken() => storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clear() => storage.delete(key: _tokenKey);
}
