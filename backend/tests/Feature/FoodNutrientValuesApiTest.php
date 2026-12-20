<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function foodNutrientValuesEditorToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function foodNutrientValuesTestRelease(string $status = 'draft'): int
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food nutrient value API test source',
        'source_code' => 'FOOD-NUTRIENT-VALUE-'.fake()->unique()->uuid(),
    ], 'data_source_id');

    return DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'nutrient-value-test-'.fake()->unique()->bothify('####'),
        'release_status' => $status,
        'published_at' => $status === 'published' ? now() : null,
    ], 'data_release_id');
}

function foodNutrientValuesTestNutrient(bool $active = true): int
{
    $unitCode = 'mg_'.fake()->unique()->numerify('######');
    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => $unitCode,
        'name_ar' => 'ملليجرام اختباري',
        'name_en' => 'Test milligram',
        'symbol' => 'mg',
        'dimension' => 'mass',
        'factor_to_base' => 1,
        'base_unit_code' => $unitCode,
        'is_active' => true,
    ], 'unit_id');

    return DB::table('nutrients')->insertGetId([
        'nutrient_code' => 'TEST_'.fake()->unique()->numerify('######'),
        'name_ar' => 'مغذٍ اختباري',
        'name_en' => 'Test nutrient',
        'nutrient_group' => 'other',
        'unit_id' => $unitId,
        'is_active' => $active,
    ], 'nutrient_id');
}

function foodNutrientValuesTestItem(int $releaseId): int
{
    return DB::table('food_items')->insertGetId([
        'name_ar' => 'عنصر غذائي اختباري',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
}

function foodNutrientValuesPayload(int $nutrientId, array $overrides = []): array
{
    return array_merge([
        'nutrient_id' => $nutrientId,
        'food_state' => 'raw',
        'nutrient_amount' => '0',
        'basis_g' => '100',
    ], $overrides);
}

it('creates and lists nutrient values with nutrient units, release ownership, and audit history', function () {
    $token = foodNutrientValuesEditorToken();
    $releaseId = foodNutrientValuesTestRelease();
    $foodItemId = foodNutrientValuesTestItem($releaseId);
    $nutrientId = foodNutrientValuesTestNutrient();

    $created = $this->withToken($token)->postJson(
        "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
        foodNutrientValuesPayload($nutrientId, ['quality_note' => 'Verified zero fixture.']),
    );
    $created->assertCreated()
        ->assertJsonPath('data.food_item_id', $foodItemId)
        ->assertJsonPath('data.nutrient_id', $nutrientId)
        ->assertJsonPath('data.nutrient.measurement_unit.symbol', 'mg')
        ->assertJsonPath('data.food_state', 'raw')
        ->assertJsonPath('data.nutrient_amount', '0.00000000')
        ->assertJsonPath('data.basis_g', '100.000')
        ->assertJsonPath('data.data_release_id', $releaseId)
        ->assertJsonPath(
            'data.data_release.data_source.source_name',
            'Food nutrient value API test source',
        )
        ->assertJsonPath('data.quality_note', 'Verified zero fixture.');

    expect(str_starts_with(
        $created->json('data.data_release.version_label'),
        'nutrient-value-test-',
    ))->toBeTrue();

    $valueId = $created->json('data.food_nutrient_value_id');
    $auditEvent = DB::table('data_audit_events')
        ->where('entity_type', 'food_nutrient_values')
        ->where('entity_id', $valueId)
        ->first();
    expect($auditEvent->event_type)->toBe('change');
    expect($auditEvent->action_name)->toBe('create');
    expect($auditEvent->actor_user_id)->not->toBeNull();
    expect(json_decode($auditEvent->new_data, true)['data_release_id'])->toBe($releaseId);

    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values")
        ->assertOk()
        ->assertJsonPath('data.0.food_nutrient_value_id', $valueId);
    $this->withToken($token)
        ->getJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values/{$valueId}",
        )
        ->assertOk()
        ->assertJsonPath('data.nutrient_amount', '0.00000000');

    $otherFoodItemId = foodNutrientValuesTestItem($releaseId);
    $this->withToken($token)
        ->getJson(
            "/api/v1/staff/reference/food-items/{$otherFoodItemId}/nutrient-values/{$valueId}",
        )
        ->assertNotFound();
});

it('updates nutrient values and enforces draft ownership and unique food-state-basis tuples', function () {
    $token = foodNutrientValuesEditorToken();
    $releaseId = foodNutrientValuesTestRelease();
    $foodItemId = foodNutrientValuesTestItem($releaseId);
    $nutrientId = foodNutrientValuesTestNutrient();
    $firstId = DB::table('food_nutrient_values')->insertGetId([
        ...foodNutrientValuesPayload($nutrientId, [
            'nutrient_amount' => '5.25000000',
        ]),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_nutrient_value_id');
    $secondId = DB::table('food_nutrient_values')->insertGetId([
        ...foodNutrientValuesPayload($nutrientId, [
            'food_state' => 'cooked',
            'nutrient_amount' => '4.00000000',
        ]),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_nutrient_value_id');

    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values/{$firstId}",
            ['nutrient_amount' => '6.12500000', 'quality_note' => 'Updated test note.'],
        )
        ->assertOk()
        ->assertJsonPath('data.nutrient_amount', '6.12500000')
        ->assertJsonPath('data.quality_note', 'Updated test note.');

    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values/{$secondId}",
            ['food_state' => 'raw'],
        )
        ->assertUnprocessable();

    expect(DB::table('data_audit_events')
        ->where('entity_type', 'food_nutrient_values')
        ->where('entity_id', $firstId)
        ->where('action_name', 'update')
        ->count())->toBe(1);
    $audit = DB::table('data_audit_events')
        ->where('entity_type', 'food_nutrient_values')
        ->where('entity_id', $firstId)
        ->where('action_name', 'update')
        ->first();
    expect(json_decode($audit->old_data, true)['nutrient_amount'])->toBe('5.25000000');
    expect(json_decode($audit->new_data, true)['nutrient_amount'])->toBe('6.12500000');

    DB::table('data_releases')
        ->where('data_release_id', $releaseId)
        ->update(['release_status' => 'approved']);
    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values/{$firstId}",
            ['quality_note' => 'Change after approval.'],
        )
        ->assertConflict()
        ->assertJsonPath('code', 'food_item_release_not_draft');
});

it('rejects invalid nutrient values, inactive nutrient selection, and client-controlled releases', function () {
    $token = foodNutrientValuesEditorToken();
    $releaseId = foodNutrientValuesTestRelease();
    $foodItemId = foodNutrientValuesTestItem($releaseId);
    $nutrientId = foodNutrientValuesTestNutrient();
    $inactiveNutrientId = foodNutrientValuesTestNutrient(active: false);

    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($nutrientId, ['nutrient_amount' => '-1']),
        )
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($nutrientId, ['basis_g' => '0']),
        )
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($inactiveNutrientId),
        )
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($nutrientId, ['data_release_id' => $releaseId]),
        )
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($nutrientId, ['food_state' => 'boiled']),
        )
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($nutrientId, [
                'nutrient_amount' => '9999999999.99999999',
                'basis_g' => '9999999.999',
            ]),
        )
        ->assertCreated()
        ->assertJsonPath('data.nutrient_amount', '9999999999.99999999')
        ->assertJsonPath('data.basis_g', '9999999.999');
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values",
            foodNutrientValuesPayload($nutrientId, [
                'food_state' => 'cooked',
                'nutrient_amount' => '1.123456789',
            ]),
        )
        ->assertUnprocessable();
});

it('allows reviewers to read nutrient values but denies writes', function () {
    $releaseId = foodNutrientValuesTestRelease();
    $foodItemId = foodNutrientValuesTestItem($releaseId);
    $nutrientId = foodNutrientValuesTestNutrient();
    $reviewerToken = foodNutrientValuesEditorToken('reviewer');
    $path = "/api/v1/staff/reference/food-items/{$foodItemId}/nutrient-values";

    $this->withToken($reviewerToken)->getJson($path)->assertOk();
    $this->withToken($reviewerToken)
        ->postJson($path, foodNutrientValuesPayload($nutrientId))
        ->assertForbidden();
});
