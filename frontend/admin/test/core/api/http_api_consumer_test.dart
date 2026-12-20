import 'dart:io';

import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/core/api/http_api_consumer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('sends JSON with bearer auth and decodes the API response', () async {
    http.Request? sentRequest;
    final consumer = HttpApiConsumer(
      baseUrl: 'http://api.example.test/api/v1',
      accessToken: 'test-token',
      clientFactory: () => MockClient((request) async {
        sentRequest = request;
        return http.Response('{"data":{"saved":true}}', 200);
      }),
    );

    final response = await consumer.send(
      const ApiRequest(
        path: '/staff/reference/food-items',
        method: 'POST',
        body: {'name_ar': 'عنصر اختباري'},
        headers: {'X-Request-Id': 'request-1'},
      ),
    );

    expect(
      sentRequest?.url.toString(),
      'http://api.example.test/api/v1/staff/reference/food-items',
    );
    expect(sentRequest?.method, 'POST');
    expect(sentRequest?.headers['Accept'], 'application/json');
    expect(sentRequest?.headers['Authorization'], 'Bearer test-token');
    expect(sentRequest?.headers['X-Request-Id'], 'request-1');
    expect(
      sentRequest?.headers['Content-Type'],
      'application/json; charset=utf-8',
    );
    expect(sentRequest?.body, '{"name_ar":"عنصر اختباري"}');
    expect(response.statusCode, 200);
    expect(response.body, {
      'data': {'saved': true},
    });
  });

  test(
    'keeps desktop CSV multipart uploads with the field name and MIME type',
    () async {
      final directory = await Directory.systemTemp.createTemp();
      final file = File('${directory.path}\\units.csv');
      await file.writeAsString('unit_code,name_ar');
      http.Request? sentRequest;

      try {
        final consumer = HttpApiConsumer(
          baseUrl: 'http://api.example.test/api/v1',
          accessToken: '',
          clientFactory: () => MockClient((request) async {
            sentRequest = request;
            return http.Response('', 200);
          }),
        );

        final response = await consumer.send(
          ApiRequest(
            path: '/staff/reference/measurement-units/import',
            method: 'POST',
            multipartFilePath: file.path,
            multipartFieldName: 'file',
          ),
        );

        expect(response.statusCode, 200);
        expect(
          sentRequest?.headers['Content-Type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(
          sentRequest?.body,
          contains('name="file"; filename="units.csv"'),
        );
        expect(sentRequest?.body, contains('content-type: text/csv'));
        expect(sentRequest?.body, contains('unit_code,name_ar'));
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test('leaves an empty response body as null', () async {
    final consumer = HttpApiConsumer(
      baseUrl: 'http://api.example.test/api/v1',
      accessToken: '',
      clientFactory: () => MockClient((_) async => http.Response('', 204)),
    );

    final response = await consumer.send(
      const ApiRequest(path: '/staff/reference/food-items'),
    );

    expect(response.statusCode, 204);
    expect(response.body, isNull);
  });
}
