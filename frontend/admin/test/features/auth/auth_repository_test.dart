import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/core/session/session_ports.dart';
import 'package:admin/features/admin/auth/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApiConsumer extends Mock implements ApiConsumer {}

void main() {
  setUpAll(() {
    registerFallbackValue(const ApiRequest(path: '/fallback'));
  });

  test('login stores token and sets transport token', () async {
    final api = MockApiConsumer();
    final session = InMemorySessionStore();
    when(() => api.send(any())).thenAnswer(
      (_) async => const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'token': 'test-token',
            'account': {'user_id': 1},
          },
        },
      ),
    );

    await AuthRepository(
      apiConsumer: api,
      sessionStore: session,
    ).login(email: 'staff@example.test', password: 'password');

    expect(await session.readToken(), 'test-token');
    verify(() => api.setAccessToken('test-token')).called(1);
  });

  test('failed login does not store a token', () async {
    final api = MockApiConsumer();
    final session = InMemorySessionStore();
    when(
      () => api.send(any()),
    ).thenAnswer((_) async => const ApiResponse(statusCode: 401, body: null));

    expect(
      AuthRepository(
        apiConsumer: api,
        sessionStore: session,
      ).login(email: 'staff@example.test', password: 'wrong'),
      throwsA(isA<StateError>()),
    );
    expect(await session.readToken(), isNull);
  });
}
