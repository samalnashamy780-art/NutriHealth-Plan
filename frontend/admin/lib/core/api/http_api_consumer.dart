import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'api_consumer.dart';

class HttpApiConsumer implements ApiConsumer {
  HttpApiConsumer({
    required this.baseUrl,
    required String accessToken,
    http.Client Function()? clientFactory,
  }) : _accessToken = accessToken,
       _clientFactory = clientFactory ?? _createClient;

  final String baseUrl;
  final http.Client Function() _clientFactory;
  String _accessToken;

  static http.Client _createClient() => http.Client();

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
    final headers = <String, String>{
      'Accept': 'application/json',
      if (_accessToken.isNotEmpty) 'Authorization': 'Bearer $_accessToken',
      ...request.headers,
    };

    late final http.BaseRequest outgoingRequest;
    if (request.multipartFilePath != null) {
      if (kIsWeb) {
        throw UnsupportedError(
          'Uploading a local file path is not supported in the browser.',
        );
      }

      final multipartRequest = http.MultipartRequest(request.method, uri)
        ..headers.addAll(headers)
        ..files.add(
          await http.MultipartFile.fromPath(
            request.multipartFieldName,
            request.multipartFilePath!,
            contentType: http.MediaType('text', 'csv'),
          ),
        );
      outgoingRequest = multipartRequest;
    } else {
      final jsonRequest = http.Request(request.method, uri)
        ..headers.addAll(headers);
      if (request.body != null) {
        jsonRequest
          ..headers['Content-Type'] = 'application/json; charset=utf-8'
          ..body = jsonEncode(request.body);
      }
      outgoingRequest = jsonRequest;
    }

    final client = _clientFactory();
    try {
      final response = await http.Response.fromStream(
        await client.send(outgoingRequest),
      );
      final body = response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode == 422 && body is Map) {
        final errors = body['errors'];
        final messages = <String>[];
        if (errors is Map) {
          for (final fieldErrors in errors.values) {
            if (fieldErrors is List) {
              messages.addAll(fieldErrors.whereType<String>());
            }
          }
        }
        if (body['message'] is String) {
          messages.insert(0, body['message'] as String);
        }
        throw StateError(
          messages.isEmpty
              ? 'Request validation failed.'
              : messages.toSet().join('\n'),
        );
      }

      return ApiResponse(statusCode: response.statusCode, body: body);
    } finally {
      client.close();
    }
  }
}
