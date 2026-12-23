<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function nutritionPlanMember(string $role = 'member'): array
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return [$user, $user->createToken('test')->plainTextToken];
}

function storedNutritionPlan(int $userId, array $overrides = []): int
{
    return DB::table('nutrition_plans')->insertGetId(array_merge([
        'user_id' => $userId,
        'plan_name' => 'Existing test plan',
        'plan_objective' => 'balanced',
        'plan_status' => 'draft',
        'start_date' => '2026-12-24',
    ], $overrides), 'nutrition_plan_id');
}

it('creates a draft plan for the authenticated member', function () {
    [$user, $token] = nutritionPlanMember();
    [$otherUser] = nutritionPlanMember();

    auth()->forgetGuards();
    $response = $this->withToken($token)
        ->postJson('/api/v1/member/plans', [
            'user_id' => $otherUser->user_id,
            'plan_name' => 'My manual plan',
            'plan_objective' => 'maintain',
            'plan_status' => 'active',
            'start_date' => '2026-12-24',
            'end_date' => '2027-01-06',
            'notes' => 'Created by the member.',
        ])
        ->assertCreated()
        ->assertJsonPath('data.user_id', $user->user_id)
        ->assertJsonPath('data.plan_name', 'My manual plan')
        ->assertJsonPath('data.plan_objective', 'maintain')
        ->assertJsonPath('data.plan_status', 'draft')
        ->assertJsonPath('data.start_date', '2026-12-24')
        ->assertJsonPath('data.end_date', '2027-01-06')
        ->assertJsonPath('data.algorithm_version', null);

    expect(DB::table('nutrition_plans')
        ->where('nutrition_plan_id', $response->json('data.nutrition_plan_id'))
        ->value('user_id'))->toBe($user->user_id);
});

it('lists and shows only plans owned by the authenticated member', function () {
    [$owner, $token] = nutritionPlanMember();
    [$otherUser] = nutritionPlanMember();
    $ownPlanId = storedNutritionPlan($owner->user_id);
    $activePlanId = storedNutritionPlan($owner->user_id, [
        'plan_name' => 'Active test plan',
        'plan_status' => 'active',
    ]);
    $otherPlanId = storedNutritionPlan($otherUser->user_id);

    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson('/api/v1/member/plans')
        ->assertOk()
        ->assertJsonPath('meta.total', 2)
        ->assertJsonFragment(['nutrition_plan_id' => $ownPlanId])
        ->assertJsonFragment(['nutrition_plan_id' => $activePlanId])
        ->assertJsonMissing(['nutrition_plan_id' => $otherPlanId]);

    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson('/api/v1/member/plans?plan_status=active')
        ->assertOk()
        ->assertJsonPath('meta.total', 1)
        ->assertJsonPath('data.0.nutrition_plan_id', $activePlanId);

    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson("/api/v1/member/plans/$ownPlanId")
        ->assertOk()
        ->assertJsonPath('data.nutrition_plan_id', $ownPlanId);

    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson("/api/v1/member/plans/$otherPlanId")
        ->assertNotFound();
});

it('validates plan objective and date range', function () {
    [, $token] = nutritionPlanMember();

    auth()->forgetGuards();
    $this->withToken($token)
        ->postJson('/api/v1/member/plans', [
            'plan_name' => 'Invalid plan',
            'plan_objective' => 'unknown',
            'start_date' => '2026-12-25',
            'end_date' => '2026-12-24',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['plan_objective', 'end_date']);
});

it('restricts plan endpoints to member accounts', function () {
    [, $token] = nutritionPlanMember('administrator');

    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson('/api/v1/member/plans')
        ->assertForbidden()
        ->assertJsonPath('code', 'forbidden')
        ->assertJsonPath('message', 'Insufficient account role.');
});
