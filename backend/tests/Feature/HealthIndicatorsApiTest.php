<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function healthIndicatorToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function healthIndicatorUnit(): int
{
    $baseCode = 'HI_BASE_'.uniqid();
    $baseId = DB::table('measurement_units')->insertGetId([
        'unit_code' => $baseCode,
        'name_ar' => 'وحدة أساس',
        'name_en' => 'Indicator base unit',
        'symbol' => 'base',
        'dimension' => 'other',
        'factor_to_base' => 1,
        'base_unit_code' => $baseCode,
        'is_active' => true,
    ], 'unit_id');

    return DB::table('measurement_units')->insertGetId([
        'unit_code' => 'HI_UNIT_'.uniqid(),
        'name_ar' => 'وحدة مؤشرات',
        'name_en' => 'Indicator unit',
        'symbol' => 'hi',
        'dimension' => 'other',
        'factor_to_base' => 1,
        'base_unit_code' => $baseCode,
        'is_active' => true,
    ], 'unit_id');
}

it('creates lists shows and updates numeric and text indicators', function () {
    $token = healthIndicatorToken();
    $unitId = healthIndicatorUnit();

    $numeric = $this->withToken($token)->postJson('/api/v1/staff/medical/health-indicators', [
        'indicator_code' => 'TEST_WEIGHT',
        'name_ar' => 'الوزن',
        'name_en' => 'Weight',
        'indicator_type' => 'anthropometric',
        'default_unit_id' => $unitId,
        'value_kind' => 'numeric',
    ]);
    $numeric->assertCreated()
        ->assertJsonPath('data.value_kind', 'numeric')
        ->assertJsonPath('data.default_unit_id', $unitId);

    $text = $this->withToken($token)->postJson('/api/v1/staff/medical/health-indicators', [
        'indicator_code' => 'TEST_STATUS',
        'name_ar' => 'الحالة',
        'indicator_type' => 'other',
        'value_kind' => 'text',
    ]);
    $text->assertCreated()
        ->assertJsonPath('data.value_kind', 'text')
        ->assertJsonPath('data.default_unit_id', null);

    $id = $numeric->json('data.health_indicator_id');
    $this->withToken($token)
        ->getJson('/api/v1/staff/medical/health-indicators?search=TEST_WEIGHT')
        ->assertOk()
        ->assertJsonPath('data.0.health_indicator_id', $id);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/medical/health-indicators/$id", [
            'name_en' => 'Body weight',
        ])
        ->assertOk()
        ->assertJsonPath('data.name_en', 'Body weight');
});

it('rejects numeric indicators without units and text indicators with units', function () {
    $token = healthIndicatorToken();
    $unitId = healthIndicatorUnit();

    $this->withToken($token)
        ->postJson('/api/v1/staff/medical/health-indicators', [
            'indicator_code' => 'NUMERIC_NO_UNIT',
            'name_ar' => 'رقمي',
            'indicator_type' => 'laboratory',
            'value_kind' => 'numeric',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('default_unit_id');

    $this->withToken($token)
        ->postJson('/api/v1/staff/medical/health-indicators', [
            'indicator_code' => 'TEXT_WITH_UNIT',
            'name_ar' => 'نصي',
            'indicator_type' => 'other',
            'value_kind' => 'text',
            'default_unit_id' => $unitId,
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('default_unit_id');
});

it('allows reviewers to read indicators but denies writes', function () {
    $reviewerToken = healthIndicatorToken('reviewer');

    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/medical/health-indicators')
        ->assertOk();

    $this->withToken($reviewerToken)
        ->postJson('/api/v1/staff/medical/health-indicators', [
            'indicator_code' => 'DENIED',
            'name_ar' => 'ممنوع',
            'indicator_type' => 'other',
            'value_kind' => 'text',
        ])
        ->assertForbidden();
});
