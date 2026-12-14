<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('enforces nutrient criterion context, reference values, bounds, and stage ownership', function () {
    expect(Schema::hasTable('nutrient_criteria'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'g',
    ], 'unit_id');
    $nutrientId = DB::table('nutrients')->insertGetId([
        'nutrient_code' => 'PROTEIN_G',
        'name_ar' => 'بروتين',
        'nutrient_group' => 'protein',
        'unit_id' => $unitId,
    ], 'nutrient_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Nutrient criteria source',
        'source_code' => 'NUTRIENT-CRITERIA-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');

    $populationCriterionId = DB::table('nutrient_criteria')->insertGetId([
        'data_release_id' => $releaseId,
        'criterion_code' => 'PROTEIN-RDA',
        'nutrient_id' => $nutrientId,
        'intake_reference_type' => 'rda',
        'target_value' => 50,
        'unit_id' => $unitId,
        'value_basis' => 'per_day',
        'applicability_conditions' => json_encode([[
            'attribute' => 'health_indicator',
            'code' => 'BODY_WEIGHT',
            'operator' => 'gte',
            'value' => 50,
            'unit_code' => 'kg',
        ]], JSON_THROW_ON_ERROR),
    ], 'nutrient_criterion_id');

    expect(DB::table('nutrient_criteria')
        ->where('nutrient_criterion_id', $populationCriterionId)
        ->value('review_status'))->toBe('draft');
    expect(json_decode(
        DB::table('nutrient_criteria')
            ->where('nutrient_criterion_id', $populationCriterionId)
            ->value('applicability_conditions'),
        true,
        512,
        JSON_THROW_ON_ERROR,
    ))->toBe([[
        'attribute' => 'health_indicator',
        'code' => 'BODY_WEIGHT',
        'operator' => 'gte',
        'value' => 50,
        'unit_code' => 'kg',
    ]]);

    expect(fn () => DB::table('nutrient_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'PROTEIN-RDA',
        'nutrient_id' => $nutrientId,
        'intake_reference_type' => 'rda',
        'target_value' => 60,
        'unit_id' => $unitId,
        'value_basis' => 'per_day',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrient_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'PROTEIN-UL-INVALID',
        'nutrient_id' => $nutrientId,
        'intake_reference_type' => 'ul',
        'target_value' => 100,
        'unit_id' => $unitId,
        'value_basis' => 'per_day',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrient_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'PROTEIN-ORDER-INVALID',
        'nutrient_id' => $nutrientId,
        'intake_reference_type' => 'other',
        'value_min' => 60,
        'target_value' => 50,
        'unit_id' => $unitId,
        'value_basis' => 'per_day',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrient_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'PROTEIN-NO-VALUE',
        'nutrient_id' => $nutrientId,
        'intake_reference_type' => 'other',
    ]))->toThrow(QueryException::class);

    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'RENAL_CRITERIA',
        'name_ar' => 'حالة كلوية',
        'condition_category' => 'renal',
    ], 'health_condition_id');
    $otherConditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'HEPATIC_CRITERIA',
        'name_ar' => 'حالة كبدية',
        'condition_category' => 'hepatic',
    ], 'health_condition_id');
    $stageId = DB::table('disease_stages')->insertGetId([
        'health_condition_id' => $conditionId,
        'classification_system' => 'ckd',
        'stage_code' => 'G3',
        'name_ar' => 'المرحلة الثالثة',
        'data_source_id' => $sourceId,
    ], 'disease_stage_id');

    DB::table('nutrient_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'RENAL-PROTEIN-LIMIT',
        'nutrient_id' => $nutrientId,
        'health_condition_id' => $conditionId,
        'disease_stage_id' => $stageId,
        'relationship_type' => 'limit_or_reduce',
        'recommendation_text' => 'Limit intake according to clinical guidance.',
    ]);

    expect(fn () => DB::table('nutrient_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'WRONG-STAGE-CONDITION',
        'nutrient_id' => $nutrientId,
        'health_condition_id' => $otherConditionId,
        'disease_stage_id' => $stageId,
        'relationship_type' => 'monitor',
        'recommendation_text' => 'Monitor.',
    ]))->toThrow(QueryException::class);
});

it('enforces indicator criterion numeric and text shapes, staging, and population bounds', function () {
    expect(Schema::hasTable('indicator_criteria'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'mmol',
        'name_ar' => 'مليمول',
        'symbol' => 'mmol',
        'dimension' => 'molar_concentration',
        'base_unit_code' => 'mmol',
    ], 'unit_id');
    $numericIndicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'SERUM_MARKER',
        'name_ar' => 'مؤشر مخبري',
        'indicator_type' => 'laboratory',
        'default_unit_id' => $unitId,
    ], 'health_indicator_id');
    $textIndicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'TEST_RESULT',
        'name_ar' => 'نتيجة الفحص',
        'indicator_type' => 'laboratory',
        'value_kind' => 'text',
    ], 'health_indicator_id');
    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'INDICATOR_CRITERIA',
        'name_ar' => 'حالة صحية',
        'condition_category' => 'other',
    ], 'health_condition_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Indicator criteria source',
        'source_code' => 'INDICATOR-CRITERIA-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');

    $numericCriterionId = DB::table('indicator_criteria')->insertGetId([
        'data_release_id' => $releaseId,
        'criterion_code' => 'SERUM-MARKER-RANGE',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'indicator_purpose' => 'monitoring',
        'value_min' => 5,
        'value_max' => 15,
        'unit_id' => $unitId,
    ], 'indicator_criterion_id');
    $textCriterionId = DB::table('indicator_criteria')->insertGetId([
        'data_release_id' => $releaseId,
        'criterion_code' => 'TEST-RESULT-POSITIVE',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $textIndicatorId,
        'value_kind' => 'text',
        'indicator_purpose' => 'diagnosis',
        'expected_text' => 'positive',
    ], 'indicator_criterion_id');

    expect(DB::table('indicator_criteria')
        ->where('indicator_criterion_id', $numericCriterionId)
        ->value('min_inclusive'))->toBe(1)
        ->and(DB::table('indicator_criteria')
            ->where('indicator_criterion_id', $textCriterionId)
            ->value('expected_text'))->toBe('positive');

    expect(fn () => DB::table('indicator_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'NUMERIC-MISSING-UNIT',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'indicator_purpose' => 'monitoring',
        'value_min' => 5,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('indicator_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'TEXT-WITH-UNIT',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $textIndicatorId,
        'value_kind' => 'text',
        'indicator_purpose' => 'diagnosis',
        'expected_text' => 'positive',
        'unit_id' => $unitId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('indicator_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'STAGING-WITHOUT-STAGE',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'indicator_purpose' => 'staging',
        'value_min' => 5,
        'unit_id' => $unitId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('indicator_criteria')->insert([
        'data_release_id' => $releaseId,
        'criterion_code' => 'INVALID-BOUNDS',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'indicator_purpose' => 'monitoring',
        'value_min' => 5,
        'min_inclusive' => false,
        'value_max' => 5,
        'unit_id' => $unitId,
    ]))->toThrow(QueryException::class);
});

it('links exactly one criterion type to plans, prevents duplicates, and cascades with the plan', function () {
    expect(Schema::hasTable('plan_applied_criteria'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'kcal',
        'name_ar' => 'سعرة حرارية',
        'symbol' => 'kcal',
        'dimension' => 'energy',
        'base_unit_code' => 'kcal',
    ], 'unit_id');
    $nutrientId = DB::table('nutrients')->insertGetId([
        'nutrient_code' => 'ENERGY_KCAL',
        'name_ar' => 'الطاقة',
        'nutrient_group' => 'energy',
        'unit_id' => $unitId,
    ], 'nutrient_id');
    $indicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'BMI_VALUE',
        'name_ar' => 'مؤشر كتلة الجسم',
        'indicator_type' => 'anthropometric',
        'default_unit_id' => $unitId,
    ], 'health_indicator_id');
    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'PLAN_CRITERIA',
        'name_ar' => 'حالة الخطة',
        'condition_category' => 'other',
    ], 'health_condition_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Applied criteria source',
        'source_code' => 'APPLIED-CRITERIA-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $nutrientCriterionId = DB::table('nutrient_criteria')->insertGetId([
        'data_release_id' => $releaseId,
        'criterion_code' => 'ENERGY-RDA',
        'nutrient_id' => $nutrientId,
        'intake_reference_type' => 'rda',
        'target_value' => 2000,
        'unit_id' => $unitId,
        'value_basis' => 'per_day',
    ], 'nutrient_criterion_id');
    $indicatorCriterionId = DB::table('indicator_criteria')->insertGetId([
        'data_release_id' => $releaseId,
        'criterion_code' => 'BMI-RANGE',
        'health_condition_id' => $conditionId,
        'health_indicator_id' => $indicatorId,
        'value_kind' => 'numeric',
        'indicator_purpose' => 'monitoring',
        'value_min' => 18.5,
        'value_max' => 24.9,
        'unit_id' => $unitId,
    ], 'indicator_criterion_id');
    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Applied Criteria User',
        'email' => 'applied-criteria@example.test',
        'password_hash' => 'test-hash',
    ], 'user_id');
    $planId = DB::table('nutrition_plans')->insertGetId([
        'user_id' => $userId,
        'plan_name' => 'خطة المعايير',
        'plan_objective' => 'therapeutic',
        'start_date' => '2026-12-01',
    ], 'nutrition_plan_id');

    $nutrientLinkId = DB::table('plan_applied_criteria')->insertGetId([
        'nutrition_plan_id' => $planId,
        'nutrient_criterion_id' => $nutrientCriterionId,
    ], 'plan_applied_criterion_id');
    DB::table('plan_applied_criteria')->insert([
        'nutrition_plan_id' => $planId,
        'indicator_criterion_id' => $indicatorCriterionId,
    ]);

    expect(fn () => DB::table('plan_applied_criteria')->insert([
        'nutrition_plan_id' => $planId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_applied_criteria')->insert([
        'nutrition_plan_id' => $planId,
        'nutrient_criterion_id' => $nutrientCriterionId,
        'indicator_criterion_id' => $indicatorCriterionId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_applied_criteria')->insert([
        'nutrition_plan_id' => $planId,
        'nutrient_criterion_id' => $nutrientCriterionId,
    ]))->toThrow(QueryException::class);

    DB::table('nutrition_plans')->where('nutrition_plan_id', $planId)->delete();

    expect(DB::table('plan_applied_criteria')
        ->where('plan_applied_criterion_id', $nutrientLinkId)
        ->exists())->toBeFalse();
});
