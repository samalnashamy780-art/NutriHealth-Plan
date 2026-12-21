import 'package:flutter_test/flutter_test.dart';
import 'package:admin/features/admin/criteria/domain/indicator_criterion.dart';
import 'package:admin/features/admin/criteria/domain/nutrient_criterion.dart';

void main() {
  test('nutrient criterion derives its health condition from its stage', () {
    final criterion = NutrientCriterion.fromJson({
      'nutrient_criterion_id': 1,
      'data_release_id': 2,
      'criterion_code': 'NUTRIENT-1',
      'nutrient_id': 3,
      'disease_stage_id': 4,
      'intake_reference_type': 'rda',
      'relationship_type': null,
      'recommendation_text': null,
      'value_min': null,
      'target_value': 50,
      'value_max': null,
      'upper_limit_value': null,
      'unit_id': null,
      'value_basis': null,
      'age_min_months': null,
      'age_max_months': null,
      'sex': null,
      'physiological_state': null,
      'conditions_match': 'all',
      'applicability_conditions': null,
      'exceptions_and_cautions': null,
      'rationale': null,
      'source_location': null,
      'evidence_grade': null,
      'review_status': 'draft',
      'nutrient': {
        'nutrient_id': 3,
        'nutrient_code': 'NUTRIENT',
        'name_ar': 'عنصر غذائي',
        'name_en': null,
      },
      'health_condition': {'health_condition_id': 5, 'name_ar': 'حالة صحية'},
      'disease_stage': {'stage_code': 'STAGE-1'},
      'data_release': {
        'release_status': 'draft',
        'version_label': '1.0',
        'data_source': {'source_name': 'Test source'},
      },
    });

    expect(criterion.healthConditionId, 5);
    expect(criterion.healthConditionNameAr, 'حالة صحية');
    expect(criterion.diseaseStageCode, 'STAGE-1');
  });

  test('indicator criterion accepts a missing stage and condition', () {
    final criterion = IndicatorCriterion.fromJson({
      'indicator_criterion_id': 1,
      'data_release_id': 2,
      'criterion_code': 'INDICATOR-1',
      'disease_stage_id': null,
      'health_indicator_id': 3,
      'value_kind': 'numeric',
      'indicator_purpose': 'monitoring',
      'value_min': 1,
      'min_inclusive': true,
      'value_max': 5,
      'max_inclusive': true,
      'expected_text': null,
      'unit_id': null,
      'age_min_months': null,
      'age_max_months': null,
      'sex': null,
      'physiological_state': null,
      'exceptions_and_cautions': null,
      'rationale': null,
      'source_location': null,
      'evidence_grade': null,
      'review_status': 'draft',
      'health_condition': null,
      'disease_stage': null,
      'health_indicator': {
        'health_indicator_id': 3,
        'indicator_code': 'INDICATOR',
        'name_ar': 'مؤشر صحي',
      },
      'data_release': {
        'release_status': 'draft',
        'version_label': '1.0',
        'data_source': {'source_name': 'Test source'},
      },
    });

    expect(criterion.healthConditionId, isNull);
    expect(criterion.healthConditionNameAr, isNull);
    expect(criterion.diseaseStageId, isNull);
  });
}
