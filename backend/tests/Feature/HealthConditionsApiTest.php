<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function healthCatalogToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

it('creates lists shows and updates health conditions', function () {
    $token = healthCatalogToken();

    $created = $this->withToken($token)
        ->postJson('/api/v1/staff/medical/health-conditions', [
            'condition_code' => 'TEST_CONDITION',
            'name_ar' => 'حالة اختبار',
            'name_en' => 'Test condition',
            'condition_category' => 'metabolic',
        ])
        ->assertCreated()
        ->assertJsonPath('data.condition_code', 'TEST_CONDITION');

    $id = $created->json('data.health_condition_id');
    $this->withToken($token)
        ->getJson('/api/v1/staff/medical/health-conditions?search=TEST_CONDITION')
        ->assertOk()
        ->assertJsonPath('data.0.health_condition_id', $id);
    $this->withToken($token)
        ->patchJson("/api/v1/staff/medical/health-conditions/$id", [
            'name_en' => 'Updated test condition',
        ])
        ->assertOk()
        ->assertJsonPath('data.name_en', 'Updated test condition');
});

it('creates disease stages linked to a condition and source', function () {
    $token = healthCatalogToken();
    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'STAGE_PARENT',
        'name_ar' => 'حالة مراحل',
        'condition_category' => 'renal',
    ], 'health_condition_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_code' => 'STAGE_SOURCE',
        'source_name' => 'Stage source',
        'publisher_type' => 'academic',
        'source_type' => 'guideline',
    ], 'data_source_id');

    $this->withToken($token)
        ->postJson('/api/v1/staff/medical/disease-stages', [
            'health_condition_id' => $conditionId,
            'classification_system' => 'test_system',
            'stage_code' => 'stage_1',
            'name_ar' => 'المرحلة الأولى',
            'name_en' => 'Stage one',
            'display_order' => 1,
            'data_source_id' => $sourceId,
        ])
        ->assertCreated()
        ->assertJsonPath('data.health_condition_id', $conditionId)
        ->assertJsonPath('data.data_source_id', $sourceId);
});

it('allows reviewers to read the catalogs but denies writes', function () {
    $token = healthCatalogToken('reviewer');

    $this->withToken($token)
        ->getJson('/api/v1/staff/medical/health-conditions')
        ->assertOk();
    $this->withToken($token)
        ->postJson('/api/v1/staff/medical/health-conditions', [
            'name_ar' => 'ممنوعة',
            'condition_category' => 'other',
        ])
        ->assertForbidden();
});
