import '../../../../core/api/api_consumer.dart';
import '../../../../core/session/session_ports.dart';

class AuthRepository {
  AuthRepository({required this.apiConsumer, required this.sessionStore});

  final ApiConsumer apiConsumer;
  final SessionStore sessionStore;

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/auth/login',
        method: 'POST',
        body: {'email': email, 'password': password},
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Login failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Invalid login response.');
    }
    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Invalid login data.');
    }
    final map = Map<String, dynamic>.from(data);
    final token = map['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('Login response did not include a token.');
    }
    await sessionStore.writeToken(token);
    final account = map['account'];
    if (account is Map) {
      final role = account['account_role'];
      if (role is String && role.isNotEmpty) {
        await sessionStore.writeRole(role);
      }
    }
    apiConsumer.setAccessToken(token);
    return map;
  }

  Future<void> logout() async {
    await apiConsumer.send(
      const ApiRequest(path: '/auth/logout', method: 'POST'),
    );
    await sessionStore.clear();
    apiConsumer.setAccessToken('');
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/auth/password',
        method: 'POST',
        body: {
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': confirmPassword,
        },
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Change password failed: ${response.statusCode}');
    }
    await sessionStore.clear();
    apiConsumer.setAccessToken('');
  }
}
