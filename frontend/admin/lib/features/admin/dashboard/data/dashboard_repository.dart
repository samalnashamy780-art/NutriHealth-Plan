import '../../../../core/api/api_consumer.dart';
import '../domain/dashboard_metrics.dart';

class DashboardRepository {
  DashboardRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<DashboardMetrics> fetch() async {
    final response = await apiConsumer.send(
      const ApiRequest(path: '/staff/administration/dashboard'),
    );
    if (response.statusCode != 200) {
      throw StateError('Dashboard request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> || body['data'] is! Map) {
      throw const FormatException('Invalid dashboard response.');
    }
    return DashboardMetrics.fromJson(
      Map<String, dynamic>.from(body['data'] as Map),
    );
  }
}
