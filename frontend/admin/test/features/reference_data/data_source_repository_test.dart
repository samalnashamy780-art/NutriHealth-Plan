import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/data_source_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  FixtureApiConsumer(this.responses);

  final List<ApiResponse> responses;
  final requests = <ApiRequest>[];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return responses.removeAt(0);
  }
}

const source = {
  'data_source_id': 12,
  'source_code': 'USDA-FDC',
  'source_name': 'Food composition reference',
  'publisher': 'Public health agency',
  'publisher_type': 'government',
  'description': 'Traceable data source.',
  'source_type': 'food_database',
  'publication_year': 2024,
  'source_url': 'https://example.test/food-data',
  'citation_text': 'Food composition reference, edition 2024.',
  'accessed_on': '2026-12-19',
  'license_note': 'See source terms.',
};

void main() {
  test('lists and maps data sources with filters and pagination', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [source],
          'meta': {
            'current_page': 2,
            'last_page': 3,
            'total': 61,
            'per_page': 25,
          },
        },
      ),
    ]);

    final page = await DataSourceRepository(apiConsumer: apiConsumer).list(
      page: 2,
      search: 'USDA FDC',
      publisherType: 'government',
      sourceType: 'food_database',
    );
    final query = Uri.parse(apiConsumer.requests.single.path).queryParameters;

    expect(query['search'], 'USDA FDC');
    expect(query['publisher_type'], 'government');
    expect(query['source_type'], 'food_database');
    expect(page.currentPage, 2);
    expect(page.lastPage, 3);
    expect(page.total, 61);
    expect(page.sources.single.dataSourceId, 12);
    expect(page.sources.single.publicationYear, 2024);
    expect(page.sources.single.accessedOn, '2026-12-19');
  });

  test('creates and updates data sources using governance endpoints', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(statusCode: 201, body: {'data': source}),
      const ApiResponse(statusCode: 200, body: {'data': source}),
    ]);
    final repository = DataSourceRepository(apiConsumer: apiConsumer);
    const payload = {'source_name': 'Food composition reference'};

    await repository.create(payload);
    await repository.update(12, payload);

    expect(apiConsumer.requests[0].path, '/staff/governance/data-sources');
    expect(apiConsumer.requests[0].method, 'POST');
    expect(apiConsumer.requests[0].body, payload);
    expect(apiConsumer.requests[1].path, '/staff/governance/data-sources/12');
    expect(apiConsumer.requests[1].method, 'PATCH');
  });

  test('loads source options across all pages', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [source],
          'meta': {
            'current_page': 1,
            'last_page': 2,
            'total': 101,
            'per_page': 100,
          },
        },
      ),
      ApiResponse(
        statusCode: 200,
        body: {
          'data': [
            {...source, 'data_source_id': 13, 'source_code': 'SECOND-SOURCE'},
          ],
          'meta': {
            'current_page': 2,
            'last_page': 2,
            'total': 101,
            'per_page': 100,
          },
        },
      ),
    ]);

    final sources = await DataSourceRepository(
      apiConsumer: apiConsumer,
    ).listAll();

    expect(sources.map((item) => item.dataSourceId), [12, 13]);
    expect(apiConsumer.requests, hasLength(2));
    expect(apiConsumer.requests.first.path, contains('per_page=100'));
    expect(apiConsumer.requests.last.path, contains('page=2'));
  });
}
