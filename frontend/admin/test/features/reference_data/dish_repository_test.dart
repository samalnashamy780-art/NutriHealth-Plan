import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/reference_data/data/dish_repository.dart';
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
            'dish_id': 1,
            'dish_code': 'RICE',
            'name_ar': 'أرز',
            'name_en': 'Rice',
            'description': null,
            'is_active': true,
            'rating_count': 2,
            'rating_sum': 9,
            'rating_average': 4.5,
          },
        ],
      },
    );
  }
}

void main() {
  test('maps dish ratings from API', () async {
    final dishes = await DishRepository(
      apiConsumer: FixtureApiConsumer(),
    ).list();

    expect(dishes, hasLength(1));
    expect(dishes.single.ratingAverage, 4.5);
  });
}
