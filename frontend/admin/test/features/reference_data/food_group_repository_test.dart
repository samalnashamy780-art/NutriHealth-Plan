import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/food_group_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FixtureApiConsumer implements ApiConsumer {
  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': [
          {
            'food_group_id': 1,
            'parent_group_id': null,
            'group_code': 'PLANTS',
            'name_ar': 'نباتات',
            'name_en': 'Plants',
            'description': null,
            'display_order': 0,
            'is_active': true,
          },
        ],
      },
    );
  }
}

void main() {
  test('maps food group API response', () async {
    final groups = await FoodGroupRepository(
      apiConsumer: FixtureApiConsumer(),
    ).list();

    expect(groups, hasLength(1));
    expect(groups.single.groupCode, 'PLANTS');
  });
}
