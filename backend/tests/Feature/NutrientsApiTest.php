<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function nutrientsEditorToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function nutrientsTestUnit(bool $active = true, string $unitCode = 'mg'): int
{
    return DB::table('measurement_units')->insertGetId([
        'unit_code' => $unitCode,
        'name_ar' => 'ملليجرام',
        'name_en' => 'Milligram',
        'symbol' => $unitCode,
        'dimension' => 'mass',
        'factor_to_base' => 1,
        'base_unit_code' => $unitCode,
        'is_active' => $active,
    ], 'unit_id');
}

function nutrientsPayload(int $unitId, array $overrides = []): array
{
    return array_merge([
        'nutrient_code' => 'PROTEIN_G',
        'name_ar' => 'بروتين',
        'name_en' => 'Protein',
        'nutrient_group' => 'protein',
        'unit_id' => $unitId,
        'description' => 'Protein content.',
    ], $overrides);
}

it('creates, lists, shows, and updates nutrients with their measurement units', function () {
    $token = nutrientsEditorToken();
    $unitId = nutrientsTestUnit();

    $created = $this->withToken($token)->postJson(
        '/api/v1/staff/reference/nutrients',
        nutrientsPayload($unitId),
    );
    $created->assertCreated()
        ->assertJsonPath('data.nutrient_code', 'PROTEIN_G')
        ->assertJsonPath('data.nutrient_group', 'protein')
        ->assertJsonPath('data.measurement_unit.unit_id', $unitId)
        ->assertJsonPath('data.measurement_unit.symbol', 'mg')
        ->assertJsonPath('data.is_active', true);

    $nutrientId = $created->json('data.nutrient_id');
    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/nutrients?search=protein&nutrient_group=protein')
        ->assertOk()
        ->assertJsonPath('data.0.nutrient_id', $nutrientId)
        ->assertJsonPath('meta.total', 1);
    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/nutrients/{$nutrientId}")
        ->assertOk()
        ->assertJsonPath('data.name_ar', 'بروتين');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/nutrients/{$nutrientId}", [
            'name_ar' => 'بروتين محدث',
            'is_active' => false,
        ])
        ->assertOk()
        ->assertJsonPath('data.name_ar', 'بروتين محدث')
        ->assertJsonPath('data.is_active', false);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/nutrients/{$nutrientId}", [
            'nutrient_code' => 'PROTEIN_MODIFIED',
        ])
        ->assertOk()
        ->assertJsonPath('data.nutrient_code', 'PROTEIN_MODIFIED');
});

it('validates nutrient codes, groups, units, and duplicate identifiers', function () {
    $token = nutrientsEditorToken();
    $unitId = nutrientsTestUnit();
    $inactiveUnitId = nutrientsTestUnit(active: false, unitCode: 'mg_inactive');

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/nutrients', nutrientsPayload($unitId, [
            'nutrient_code' => 'lowercase',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('nutrient_code');

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/nutrients', nutrientsPayload($unitId, [
            'nutrient_code' => 'INVALID_GROUP',
            'nutrient_group' => 'macronutrient',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('nutrient_group');

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/nutrients', nutrientsPayload($inactiveUnitId, [
            'nutrient_code' => 'INACTIVE_UNIT',
        ]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('unit_id');

    $created = $this->withToken($token)->postJson(
        '/api/v1/staff/reference/nutrients',
        nutrientsPayload($unitId),
    )->assertCreated();
    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/nutrients', nutrientsPayload($unitId))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('nutrient_code');
    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/nutrients/{$created->json('data.nutrient_id')}",
            ['name_ar' => ''],
        )
        ->assertUnprocessable()
        ->assertJsonValidationErrors('name_ar');
});

it('allows reviewers to read nutrients but denies write access', function () {
    $reviewerToken = nutrientsEditorToken('reviewer');
    $unitId = nutrientsTestUnit();
    nutrientsTestUnit(active: false, unitCode: 'mg_inactive');

    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/reference/nutrients')
        ->assertOk();
    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/reference/nutrients/lookups')
        ->assertOk()
        ->assertJsonCount(1, 'data.measurement_units')
        ->assertJsonPath('data.measurement_units.0.unit_id', $unitId);
    $this->withToken($reviewerToken)
        ->postJson('/api/v1/staff/reference/nutrients', nutrientsPayload($unitId))
        ->assertForbidden();
});
