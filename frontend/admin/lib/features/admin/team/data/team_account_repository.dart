import '../../../../core/api/api_consumer.dart';
import '../domain/team_account.dart';

class TeamAccountRepository {
  TeamAccountRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<List<TeamAccount>> list() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/team/accounts'),
    );
    if (response.statusCode != 200) {
      throw StateError('Team accounts request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Invalid team accounts response.');
    }
    return (body['data'] as List)
        .map(
          (item) =>
              TeamAccount.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<TeamAccount> create({
    required String fullName,
    required String email,
    required String accountRole,
    required String password,
    String? phone,
  }) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/team/accounts',
        method: 'POST',
        body: {
          'full_name': fullName,
          'email': email,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
          'account_role': accountRole,
          'password': password,
        },
      ),
    );
    if (response.statusCode != 201) {
      throw StateError('Create account failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid create account response.');
    }
    return TeamAccount.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }

  Future<TeamAccount> updateStatus(int userId, String status) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/team/accounts/$userId/status',
        method: 'PATCH',
        body: {'account_status': status},
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Update status failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid update status response.');
    }
    return TeamAccount.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}
