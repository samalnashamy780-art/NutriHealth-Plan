<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function observationMemberToken(): array
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'member',
    ]);

    return [$user, $user->createToken('test')->plainTextToken];
}

function observationUnitAndIndicator(string $kind = 'numeric'): array
{
    $baseCode = 'OBS_BASE_'.uniqid();
    DB::table('measurement_units')->insert([
        'unit_code' => $baseCode,
        'name_ar' => 'وحدة أساس',
        'name_en' => 'Observation base unit',
        'symbol' => 'base',
        'dimension' => 'other',
        'factor_to_base' => 1,
        'base_unit_code' => $baseCode,
        'is_active' => true,
    ]);
    $unitId = null;
    if ($kind === 'numeric') {
        $unitId = DB::table('measurement_units')->insertGetId([
            'unit_code' => 'OBS_UNIT_'.uniqid(),
            'name_ar' => 'وحدة قياس',
            'name_en' => 'Observation unit',
            'symbol' => 'obs',
            'dimension' => 'other',
            'factor_to_base' => 1,
            'base_unit_code' => $baseCode,
            'is_active' => true,
        ], 'unit_id');
    }

    $indicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'OBS_'.strtoupper(substr(md5(uniqid()), 0, 12)),
        'name_ar' => 'مؤشر اختبار',
        'name_en' => 'Observation test',
        'indicator_type' => 'laboratory',
        'default_unit_id' => $unitId,
        'value_kind' => $kind,
        'is_active' => true,
    ], 'health_indicator_id');

    return [$indicatorId, $unitId];
}

it('creates lists and deletes numeric health observations for the authenticated member', function () {
    [$user, $token] = observationMemberToken();
    [$indicatorId, $unitId] = observationUnitAndIndicator('numeric');

    auth()->forgetGuards();
    $created = $this->withToken($token)
        ->postJson('/api/v1/member/profile/health-observations', [
            'health_indicator_id' => $indicatorId,
            'value_numeric' => 72.5,
            'unit_id' => $unitId,
            'measured_at' => '2026-12-21T10:00:00Z',
            'observation_source' => 'laboratory',
            'notes' => 'Test observation.',
        ])
        ->assertCreated()
        ->assertJsonPath('data.user_id', $user->user_id)
        ->assertJsonPath('data.value_kind', 'numeric')
        ->assertJsonPath('data.unit_id', $unitId);

    $observationId = $created->json('data.observation_id');
    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson('/api/v1/member/profile/health-observations')
        ->assertOk()
        ->assertJsonPath('data.0.observation_id', $observationId);

    auth()->forgetGuards();
    $this->withToken($token)
        ->deleteJson("/api/v1/member/profile/health-observations/$observationId")
        ->assertNoContent();
});

it('rejects mismatched numeric and text observation shapes', function () {
    [, $token] = observationMemberToken();
    [$numericIndicatorId, $numericUnitId] = observationUnitAndIndicator('numeric');
    [$textIndicatorId] = observationUnitAndIndicator('text');

    auth()->forgetGuards();
    $this->withToken($token)
        ->postJson('/api/v1/member/profile/health-observations', [
            'health_indicator_id' => $numericIndicatorId,
            'value_numeric' => 10,
            'unit_id' => $numericUnitId + 999,
            'measured_at' => '2026-12-21T10:00:00Z',
        ])
        ->assertUnprocessable();

    auth()->forgetGuards();
    $this->withToken($token)
        ->postJson('/api/v1/member/profile/health-observations', [
            'health_indicator_id' => $textIndicatorId,
            'value_numeric' => 10,
            'measured_at' => '2026-12-21T10:00:00Z',
        ])
        ->assertUnprocessable();
});
