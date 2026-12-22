import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/features/admin/criteria/data/criteria_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads a nutrient criterion from its ID-based resource path', () async {
    final apiConsumer = _RecordingApiConsumer(
      const ApiResponse(statusCode: 200, body: {'data': _nutrientCriterion}),
    );

    final criterion = await CriteriaRepository(
      apiConsumer: apiConsumer,
    ).getNutrient(21);

    expect(apiConsumer.request?.path, '/staff/criteria/nutrient/21');
    expect(apiConsumer.request?.method, 'GET');
    expect(criterion.nutrientCriterionId, 21);
    expect(criterion.criterionCode, 'DEV_SYNTHETIC_NUTRIENT_CRITERION');
    expect(criterion.targetValue, 2360);
    expect(criterion.isEditable, isTrue);
  });

  test(
    'loads an indicator criterion from its ID-based resource path',
    () async {
      final apiConsumer = _RecordingApiConsumer(
        const ApiResponse(statusCode: 200, body: {'data': _indicatorCriterion}),
      );

      final criterion = await CriteriaRepository(
        apiConsumer: apiConsumer,
      ).getIndicator(31);

      expect(apiConsumer.request?.path, '/staff/criteria/indicator/31');
      expect(apiConsumer.request?.method, 'GET');
      expect(criterion.indicatorCriterionId, 31);
      expect(criterion.criterionCode, 'DEV_SYNTHETIC_INDICATOR_CRITERION');
      expect(criterion.valueMin, 10);
      expect(criterion.valueMax, 90);
      expect(criterion.isEditable, isTrue);
    },
  );
}

const _nutrientCriterion = <String, Object?>{
  'nutrient_criterion_id': 21,
  'data_release_id': 7,
  'criterion_code': 'DEV_SYNTHETIC_NUTRIENT_CRITERION',
  'nutrient_id': 13,
  'disease_stage_id': null,
  'intake_reference_type': 'other',
  'relationship_type': null,
  'recommendation_text': null,
  'value_min': null,
  'target_value': '2360.000000',
  'value_max': null,
  'upper_limit_value': null,
  'unit_id': 4,
  'value_basis': 'per_day',
  'age_min_months': null,
  'age_max_months': null,
  'sex': null,
  'physiological_state': null,
  'conditions_match': 'all',
  'applicability_conditions': null,
  'exceptions_and_cautions': null,
  'rationale': 'Synthetic test criterion only.',
  'source_location': 'SYNTHETIC_FIXTURE_ONLY',
  'evidence_grade': 'low',
  'review_status': 'draft',
  'health_condition': null,
  'disease_stage': null,
  'nutrient': {
    'nutrient_id': 13,
    'nutrient_code': 'DEV_SYNTHETIC_ENERGY',
    'name_ar': 'عنصر طاقة اصطناعي',
    'name_en': null,
  },
  'unit': {'unit_id': 4, 'symbol': 'dev-kcal'},
  'data_release': {
    'release_status': 'draft',
    'version_label': 'DEV_SYNTHETIC_DATA_V1',
    'data_source': {'source_name': 'Synthetic development fixture'},
  },
};

const _indicatorCriterion = <String, Object?>{
  'indicator_criterion_id': 31,
  'data_release_id': 7,
  'criterion_code': 'DEV_SYNTHETIC_INDICATOR_CRITERION',
  'disease_stage_id': null,
  'health_indicator_id': 12,
  'value_kind': 'numeric',
  'indicator_purpose': 'monitoring',
  'value_min': '10.000000',
  'min_inclusive': true,
  'value_max': '90.000000',
  'max_inclusive': true,
  'expected_text': null,
  'unit_id': 4,
  'age_min_months': null,
  'age_max_months': null,
  'sex': null,
  'physiological_state': null,
  'exceptions_and_cautions': null,
  'rationale': null,
  'source_location': 'SYNTHETIC_FIXTURE_ONLY',
  'evidence_grade': 'low',
  'review_status': 'draft',
  'health_condition': null,
  'disease_stage': null,
  'health_indicator': {
    'health_indicator_id': 12,
    'indicator_code': 'DEV_SYNTHETIC_NUMERIC',
    'name_ar': 'مؤشر رقمي اصطناعي',
  },
  'unit': {'unit_id': 4, 'symbol': 'dev-u'},
  'data_release': {
    'release_status': 'draft',
    'version_label': 'DEV_SYNTHETIC_DATA_V1',
    'data_source': {'source_name': 'Synthetic development fixture'},
  },
};

class _RecordingApiConsumer implements ApiConsumer {
  _RecordingApiConsumer(this.response);

  final ApiResponse response;
  ApiRequest? request;

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    this.request = request;
    return response;
  }

  @override
  void setAccessToken(String token) {}
}
