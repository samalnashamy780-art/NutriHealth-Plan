abstract interface class ApiConsumer {
  Future<Object?> send(ApiRequest request);
}

class ApiRequest {
  const ApiRequest({required this.operation});

  final String operation;
}

class UnconfiguredApiConsumer implements ApiConsumer {
  const UnconfiguredApiConsumer();

  @override
  Future<Object?> send(ApiRequest request) {
    throw StateError(
      'API transport is not configured. Add an approved contract before use.',
    );
  }
}
