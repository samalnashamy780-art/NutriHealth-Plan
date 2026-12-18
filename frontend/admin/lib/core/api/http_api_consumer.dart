import 'dart:convert';
import 'dart:io';

import 'api_consumer.dart';

class HttpApiConsumer implements ApiConsumer {
  HttpApiConsumer({required this.baseUrl, required String accessToken})
    : _accessToken = accessToken;

  final String baseUrl;
  String _accessToken;

  @override
  void setAccessToken(String token) {
    _accessToken = token;
  }

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    if (baseUrl.isEmpty) {
      throw StateError('API base URL is not configured.');
    }

    final uri = Uri.parse('$baseUrl${request.path}');
    final client = HttpClient();

    try {
      final httpRequest = await client.openUrl(request.method, uri);
      httpRequest.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (_accessToken.isNotEmpty) {
        httpRequest.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $_accessToken',
        );
      }
      request.headers.forEach((name, value) {
        httpRequest.headers.set(name, value);
      });
      if (request.multipartFilePath != null) {
        final file = File(request.multipartFilePath!);
        final bytes = await file.readAsBytes();
        final boundary =
            'flutter-${DateTime.now().microsecondsSinceEpoch.toString()}';
        httpRequest.headers.set(
          HttpHeaders.contentTypeHeader,
          'multipart/form-data; boundary=$boundary',
        );
        final filename = file.uri.pathSegments.last;
        httpRequest.write('--$boundary\r\n');
        httpRequest.write(
          'Content-Disposition: form-data; name="${request.multipartFieldName}"; filename="$filename"\r\n',
        );
        httpRequest.write('Content-Type: text/csv\r\n\r\n');
        httpRequest.add(bytes);
        httpRequest.write('\r\n--$boundary--\r\n');
      } else if (request.body != null) {
        httpRequest.headers.contentType = ContentType(
          'application',
          'json',
          charset: 'utf-8',
        );
        httpRequest.write(jsonEncode(request.body));
      }

      final httpResponse = await httpRequest.close();
      final text = await utf8.decoder.bind(httpResponse).join();
      Object? body;
      if (text.isNotEmpty) {
        body = jsonDecode(text);
      }

      return ApiResponse(statusCode: httpResponse.statusCode, body: body);
    } finally {
      client.close(force: true);
    }
  }
}
