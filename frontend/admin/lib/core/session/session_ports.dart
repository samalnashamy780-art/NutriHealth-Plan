abstract interface class SessionStore {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<void> clear();
}

class InMemorySessionStore implements SessionStore {
  const InMemorySessionStore();

  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> writeToken(String token) async {}

  @override
  Future<void> clear() async {}
}
