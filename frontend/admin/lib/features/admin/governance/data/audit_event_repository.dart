import '../../../../core/api/api_consumer.dart';
import '../domain/audit_event.dart';

class AuditEventRepository {
  AuditEventRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<AuditEventPage> list({
    int page = 1,
    int perPage = 25,
    int? dataReleaseId,
    String? eventType,
    String? reviewDecision,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      'data_release_id': ?dataReleaseId?.toString(),
      'event_type': ?eventType,
      'review_decision': ?reviewDecision,
    };
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/audit/events?${Uri(queryParameters: query).query}',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Audit events request failed: ${response.statusCode}');
    }
    final body = response.body;
    if (body is! Map<String, dynamic> ||
        body['data'] is! List ||
        body['meta'] is! Map) {
      throw const FormatException('Invalid audit events response.');
    }
    final meta = Map<String, dynamic>.from(body['meta'] as Map);
    final items = body['data'] as List;

    return AuditEventPage(
      events: items.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid audit event item.');
        }
        return AuditEvent.fromJson(Map<String, dynamic>.from(item));
      }).toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<String> export({
    String format = 'json',
    int? dataReleaseId,
    String? eventType,
    String? reviewDecision,
  }) async {
    final query = <String, String>{
      'format': format,
      'data_release_id': ?dataReleaseId?.toString(),
      'event_type': ?eventType,
      'review_decision': ?reviewDecision,
    };
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/audit/events/export?${Uri(queryParameters: query).query}',
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Audit export request failed: ${response.statusCode}');
    }
    return response.body?.toString() ?? '';
  }
}
