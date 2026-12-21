<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function criteriaCatalogToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function criteriaCatalogFixtures(): array
{
    $unitCode = 'P8_'.fake()->unique()->numerify('######');
    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => $unitCode,
        'name_ar' => 'وحدة اختبار معيار',
        'symbol' => 'u',
        'dimension' => 'mass',
        'base_unit_code' => $unitCode,
    ], 'unit_id');
    $nutrientId = DB::table('nutrients')->insertGetId([
        'nutrient_code' => 'P8_NUTRIENT_'.fake()->unique()->numerify('######'),
        'name_ar' => 'عنصر غذائي اختباري',
        'nutrient_group' => 'other',
        'unit_id' => $unitId,
    ], 'nutrient_id');
    $indicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'P8_INDICATOR_'.fake()->unique()->numerify('######'),
        'name_ar' => 'مؤشر صحي اختباري',
        'indicator_type' => 'laboratory',
        'default_unit_id' => $unitId,
        'value_kind' => 'numeric',
    ], 'health_indicator_id');
    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'P8_CONDITION_'.fake()->unique()->numerify('######'),
        'name_ar' => 'حالة صحية اختبارية',
        'condition_category' => 'other',
    ], 'health_condition_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'P8 Criteria API test source',
        'source_code' => 'P8-SOURCE-'.fake()->unique()->numerify('######'),
    ], 'data_source_id');
    $stageId = DB::table('disease_stages')->insertGetId([
        'health_condition_id' => $conditionId,
        'classification_system' => 'p8',
        'stage_code' => 'P8-STAGE',
        'name_ar' => 'مرحلة اختبارية',
        'data_source_id' => $sourceId,
    ], 'disease_stage_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'P8-'.fake()->unique()->numerify('######'),
    ], 'data_release_id');

    return compact(
        'unitId',
        'nutrientId',
        'indicatorId',
        'conditionId',
        'stageId',
        'sourceId',
        'releaseId',
    );
}

function nutrientCriterionPayload(array $fixtures, array $overrides = []): array
{
    return array_merge([
        'data_release_id' => $fixtures['releaseId'],
        'criterion_code' => 'P8-NUTRIENT-'.fake()->unique()->numerify('######'),
        'nutrient_id' => $fixtures['nutrientId'],
        'disease_stage_id' => $fixtures['stageId'],
        'intake_reference_type' => 'rda',
        'target_value' => 50,
        'unit_id' => $fixtures['unitId'],
        'value_basis' => 'per_day',
        'conditions_match' => 'all',
    ], $overrides);
}

function indicatorCriterionPayload(array $fixtures, array $overrides = []): array
{
    return array_merge([
        'data_release_id' => $fixtures['releaseId'],
        'criterion_code' => 'P8-INDICATOR-'.fake()->unique()->numerify('######'),
        'disease_stage_id' => $fixtures['stageId'],
        'health_indicator_id' => $fixtures['indicatorId'],
        'value_kind' => 'numeric',
        'indicator_purpose' => 'monitoring',
        'value_min' => 5,
        'value_max' => 15,
        'unit_id' => $fixtures['unitId'],
    ], $overrides);
}

it('creates, reads, filters, and audits nutrient criteria within a draft release', function () {
    $token = criteriaCatalogToken();
    $fixtures = criteriaCatalogFixtures();
    $path = '/api/v1/staff/criteria/nutrient';

    $created = $this->withToken($token)
        ->postJson($path, nutrientCriterionPayload($fixtures))
        ->assertCreated()
        ->assertJsonPath('data.data_release_id', $fixtures['releaseId'])
        ->assertJsonPath('data.review_status', 'draft')
        ->assertJsonPath('data.nutrient.nutrient_id', $fixtures['nutrientId'])
        ->assertJsonPath('data.data_release.release_status', 'draft')
        ->assertJsonPath('data.data_release.data_source.source_name', 'P8 Criteria API test source');

    $criterionId = $created->json('data.nutrient_criterion_id');
    $audit = DB::table('data_audit_events')
        ->where('entity_type', 'nutrient_criteria')
        ->where('entity_id', $criterionId)
        ->first();
    expect($audit->action_name)->toBe('create')
        ->and(json_decode($audit->new_data, true)['data_release_id'])
        ->toBe($fixtures['releaseId']);

    $this->withToken($token)
        ->getJson("{$path}?data_release_id={$fixtures['releaseId']}&search=P8-NUTRIENT")
        ->assertOk()
        ->assertJsonPath('meta.total', 1)
        ->assertJsonPath('data.0.nutrient_criterion_id', $criterionId);
    $this->withToken($token)
        ->getJson("{$path}/{$criterionId}")
        ->assertOk()
        ->assertJsonPath('data.criterion_code', $created->json('data.criterion_code'));

    $this->withToken($token)
        ->patchJson("{$path}/{$criterionId}", ['target_value' => 60])
        ->assertOk()
        ->assertJsonPath('data.target_value', '60.000000');
    $updateAudit = DB::table('data_audit_events')
        ->where('entity_type', 'nutrient_criteria')
        ->where('entity_id', $criterionId)
        ->where('action_name', 'update')
        ->first();
    expect(json_decode($updateAudit->old_data, true)['target_value'])->toBe('50.000000')
        ->and(json_decode($updateAudit->new_data, true)['target_value'])->toBe('60.000000');
});

it('creates indicator criteria and rejects mismatched shapes and references', function () {
    $token = criteriaCatalogToken();
    $fixtures = criteriaCatalogFixtures();
    $path = '/api/v1/staff/criteria/indicator';

    $this->withToken($token)
        ->postJson($path, indicatorCriterionPayload($fixtures))
        ->assertCreated()
        ->assertJsonPath('data.health_indicator.value_kind', 'numeric')
        ->assertJsonPath('data.health_condition.health_condition_id', $fixtures['conditionId'])
        ->assertJsonPath('data.review_status', 'draft');

    $this->withToken($token)
        ->postJson($path, indicatorCriterionPayload($fixtures, [
            'value_kind' => 'text',
            'expected_text' => 'positive',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['value_kind']);

    $this->withToken($token)
        ->postJson('/api/v1/staff/criteria/nutrient', nutrientCriterionPayload($fixtures, [
            'applicability_conditions' => [[
                'attribute' => 'health_indicator',
                'code' => 'UNKNOWN_INDICATOR',
                'operator' => 'gte',
                'value' => 5,
            ]],
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['applicability_conditions.0.code']);

    $this->withToken($token)
        ->postJson('/api/v1/staff/criteria/nutrient', nutrientCriterionPayload($fixtures, [
            'intake_reference_type' => 'amdr',
            'target_value' => null,
            'value_min' => 40,
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['value_min']);
});

it('protects criteria release lineage, draft writes, and role permissions', function () {
    $editorToken = criteriaCatalogToken();
    $reviewerToken = criteriaCatalogToken('reviewer');
    $fixtures = criteriaCatalogFixtures();
    $path = '/api/v1/staff/criteria/nutrient';
    $payload = nutrientCriterionPayload($fixtures);

    $this->withToken($editorToken)
        ->postJson($path, [...$payload, 'review_status' => 'approved'])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['review_status']);
    $this->withToken($editorToken)
        ->postJson($path, [...$payload, 'data_release_id' => 99999999])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['data_release_id']);

    $created = $this->withToken($editorToken)
        ->postJson($path, $payload)
        ->assertCreated();
    $criterionId = $created->json('data.nutrient_criterion_id');
    $this->withToken($editorToken)
        ->patchJson("{$path}/{$criterionId}", [
            'data_release_id' => $fixtures['releaseId'],
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['data_release_id']);

    auth()->forgetGuards();
    $this->withToken($reviewerToken)->getJson($path)->assertOk();
    $this->withToken($reviewerToken)
        ->postJson($path, nutrientCriterionPayload($fixtures))
        ->assertForbidden();

    DB::table('data_releases')
        ->where('data_release_id', $fixtures['releaseId'])
        ->update(['release_status' => 'approved']);
    auth()->forgetGuards();
    $this->withToken($editorToken)
        ->patchJson("{$path}/{$criterionId}", ['target_value' => 60])
        ->assertConflict();
});
