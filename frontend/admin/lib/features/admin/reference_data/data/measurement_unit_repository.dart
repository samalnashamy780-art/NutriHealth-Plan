import '../../../../core/api/api_consumer.dart';
import '../domain/measurement_unit.dart';

class MeasurementUnitRepository {
  MeasurementUnitRepository({required this.apiConsumer});

  final ApiConsumer apiConsumer;

  Future<MeasurementUnit> create(Map<String, Object?> payload) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/measurement-units',
        method: 'POST',
        body: payload,
      ),
    );
    return _parseOne(response, 201);
  }

  Future<MeasurementUnit> update(
    int unitId,
    Map<String, Object?> payload,
  ) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/measurement-units/$unitId',
        method: 'PATCH',
        body: payload,
      ),
    );
    return _parseOne(response, 200);
  }

  Future<Map<String, dynamic>> importCsv(String filePath) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path: '/staff/reference/measurement-units/import',
        method: 'POST',
        multipartFilePath: filePath,
      ),
    );
    if (response.statusCode != 200) {
      throw StateError(
        'Measurement unit import failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Invalid measurement unit import response.');
    }
    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Invalid measurement unit import data.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<List<MeasurementUnit>> list({int page = 1, int perPage = 25}) async {
    final response = await apiConsumer.send(
      ApiRequest(
        path:
            '/staff/reference/measurement-units'
            '?page=$page&per_page=$perPage',
      ),
    );

    if (response.statusCode != 200) {
      throw StateError(
        'Measurement units request failed: ${response.statusCode}',
      );
    }

    final body = response.body;
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Invalid measurement units response.');
    }
    final data = body['data'];
    if (data is! List) {
      throw const FormatException('Invalid measurement units data.');
    }

    return data.map((item) {
      if (item is! Map) {
        throw const FormatException('Invalid measurement unit item.');
      }
      return _parseUnit(Map<String, dynamic>.from(item));
    }).toList();
  }

  MeasurementUnit _parseOne(ApiResponse response, int successStatus) {
    if (response.statusCode != successStatus) {
      throw StateError(
        'Measurement unit request failed: ${response.statusCode}',
      );
    }
    final body = response.body;
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Invalid measurement unit response.');
    }
    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Invalid measurement unit data.');
    }
    return _parseUnit(Map<String, dynamic>.from(data));
  }

  MeasurementUnit _parseUnit(Map<String, dynamic> map) {
    return MeasurementUnit(
      unitId: map['unit_id'] as int,
      unitCode: map['unit_code'] as String,
      nameAr: map['name_ar'] as String,
      nameEn: map['name_en'] as String?,
      symbol: map['symbol'] as String,
      dimension: map['dimension'] as String,
      factorToBase: map['factor_to_base'] as String,
      baseUnitCode: map['base_unit_code'] as String,
      isActive: map['is_active'] as bool,
    );
  }
}
