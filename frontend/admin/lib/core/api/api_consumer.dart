abstract interface class ApiConsumer {
  Future<ApiResponse> send(ApiRequest request);

  void setAccessToken(String token);
}

class ApiRequest {
  const ApiRequest({
    required this.path,
    this.method = 'GET',
    this.headers = const {},
    this.body,
    this.multipartFilePath,
    this.multipartFieldName = 'file',
  });

  final String path;
  final String method;
  final Map<String, String> headers;
  final Object? body;
  final String? multipartFilePath;
  final String multipartFieldName;
}

class ApiResponse {
  const ApiResponse({required this.statusCode, required this.body});

  final int statusCode;
  final Object? body;
}

class UnconfiguredApiConsumer implements ApiConsumer {
  const UnconfiguredApiConsumer();

  @override
  Future<ApiResponse> send(ApiRequest request) async =>
      throw StateError('API transport is not configured.');

  @override
  void setAccessToken(String token) {}
}
