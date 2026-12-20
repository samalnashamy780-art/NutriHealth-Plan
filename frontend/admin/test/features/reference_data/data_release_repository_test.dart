import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/data_release_repository.dart';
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

const release = {
  'data_release_id': 41,
  'data_source_id': 9,
  'data_source': {
    'data_source_id': 9,
    'source_code': 'REF-SOURCE',
    'source_name': 'Reference source',
  },
  'version_label': '2026.1',
  'release_date': '2026-12-20',
  'imported_at': '2026-12-20T12:00:00.000000Z',
  'release_status': 'draft',
  'notes': 'Draft notes',
  'published_at': null,
};

void main() {
  test('lists and maps data releases with status and search filters', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': [release],
          'meta': {
            'current_page': 1,
            'last_page': 2,
            'total': 26,
            'per_page': 25,
          },
        },
      ),
    ]);

    final page = await DataReleaseRepository(
      apiConsumer: apiConsumer,
    ).list(search: '2026.1', dataSourceId: 9, releaseStatus: 'draft');
    final query = Uri.parse(apiConsumer.requests.single.path).queryParameters;

    expect(query['search'], '2026.1');
    expect(query['data_source_id'], '9');
    expect(query['release_status'], 'draft');
    expect(page.currentPage, 1);
    expect(page.lastPage, 2);
    expect(page.total, 26);
    expect(page.releases.single.sourceName, 'Reference source');
    expect(page.releases.single.isDraft, isTrue);
  });

  test('creates and updates releases through governance routes', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(statusCode: 201, body: {'data': release}),
      const ApiResponse(statusCode: 200, body: {'data': release}),
    ]);
    final repository = DataReleaseRepository(apiConsumer: apiConsumer);
    const payload = {'data_source_id': 9, 'version_label': '2026.1'};

    await repository.create(payload);
    await repository.update(41, payload);

    expect(apiConsumer.requests[0].path, '/staff/governance/data-releases');
    expect(apiConsumer.requests[0].method, 'POST');
    expect(apiConsumer.requests[1].path, '/staff/governance/data-releases/41');
    expect(apiConsumer.requests[1].method, 'PATCH');
  });

  test('sends release lifecycle governance actions', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(statusCode: 200, body: {'data': release}),
      const ApiResponse(statusCode: 200, body: {'data': release}),
      const ApiResponse(statusCode: 200, body: {'data': release}),
      const ApiResponse(statusCode: 200, body: {'data': release}),
      const ApiResponse(statusCode: 200, body: {'data': release}),
    ]);
    final repository = DataReleaseRepository(apiConsumer: apiConsumer);

    await repository.submit(41);
    await repository.review(
      dataReleaseId: 41,
      decision: 'approved',
      comments: 'Passed review.',
    );
    await repository.returnToDraft(41);
    await repository.publish(41);
    await repository.archive(41);

    expect(apiConsumer.requests.map((request) => request.path), [
      '/staff/governance/data-releases/41/submit',
      '/staff/governance/data-releases/41/review',
      '/staff/governance/data-releases/41/return-to-draft',
      '/staff/governance/data-releases/41/publish',
      '/staff/governance/data-releases/41/archive',
    ]);
    expect(
      apiConsumer.requests.every((request) => request.method == 'POST'),
      isTrue,
    );
    expect(apiConsumer.requests[1].body, {
      'decision': 'approved',
      'comments': 'Passed review.',
    });
  });

  test('loads release validation reports', () async {
    final apiConsumer = FixtureApiConsumer([
      const ApiResponse(
        statusCode: 200,
        body: {
          'data': {
            'data_release_id': 41,
            'release_status': 'draft',
            'submission': {'valid': true, 'blockers': <Map<String, Object>>[]},
            'publication': {
              'valid': false,
              'blockers': [
                {
                  'code': 'approved_review_missing',
                  'message': 'Approval is missing.',
                },
              ],
            },
          },
        },
      ),
    ]);

    final report = await DataReleaseRepository(
      apiConsumer: apiConsumer,
    ).validation(41);

    expect(
      apiConsumer.requests.single.path,
      '/staff/governance/data-releases/41/validation',
    );
    expect(report['submission']['valid'], isTrue);
    expect(report['publication']['valid'], isFalse);
  });
}
