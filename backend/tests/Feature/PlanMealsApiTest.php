<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function planMealMemberToken(): array
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'member',
    ]);

    return [$user, $user->createToken('test')->plainTextToken];
}

function planMealCreatePlan(int $userId): int
{
    return DB::table('nutrition_plans')->insertGetId([
        'user_id' => $userId,
        'plan_name' => 'P10 meal test',
        'plan_objective' => 'balanced',
        'plan_status' => 'draft',
        'start_date' => '2026-12-24',
    ], 'nutrition_plan_id');
}

function planMealCreateItemFixtures(): array
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'P10 test source',
        'source_code' => 'P10-TEST-'.fake()->unique()->uuid(),
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'P10-test',
        'release_status' => 'draft',
    ], 'data_release_id');
    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'P10G',
        'name_ar' => 'P10 gram',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'P10G',
    ], 'unit_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'P10 food',
        'data_release_id' => $releaseId,
    ], 'food_item_id');

    return [$unitId, $foodId];
}

it('creates updates lists and deletes meals in an owned draft plan', function () {
    [$user, $token] = planMealMemberToken();
    $planId = planMealCreatePlan($user->user_id);

    $created = $this->withToken($token)
        ->postJson("/api/v1/member/plans/$planId/meals", [
            'scheduled_date' => '2026-12-24',
            'meal_type' => 'breakfast',
            'sequence_no' => 1,
            'target_energy_kcal' => 400,
        ])
        ->assertCreated()
        ->assertJsonPath('data.scheduled_date', '2026-12-24')
        ->assertJsonPath('data.meal_type', 'breakfast');
    $mealId = $created->json('data.plan_meal_id');

    $this->withToken($token)
        ->patchJson("/api/v1/member/plans/$planId/meals/$mealId", [
            'target_energy_kcal' => 450,
        ])
        ->assertOk()
        ->assertJsonPath('data.target_energy_kcal', '450.000');

    $this->withToken($token)
        ->getJson("/api/v1/member/plans/$planId/meals")
        ->assertOk()
        ->assertJsonFragment(['plan_meal_id' => $mealId]);

    $this->withToken($token)
        ->deleteJson("/api/v1/member/plans/$planId/meals/$mealId")
        ->assertNoContent();
});

it('creates updates and deletes a meal item with exactly one food or recipe target', function () {
    [$user, $token] = planMealMemberToken();
    $planId = planMealCreatePlan($user->user_id);
    [$unitId, $foodId] = planMealCreateItemFixtures();
    $mealId = DB::table('plan_meals')->insertGetId([
        'nutrition_plan_id' => $planId,
        'scheduled_date' => '2026-12-24',
        'meal_type' => 'lunch',
        'sequence_no' => 1,
    ], 'plan_meal_id');

    $created = $this->withToken($token)
        ->postJson("/api/v1/member/plans/$planId/meals/$mealId/items", [
            'food_item_id' => $foodId,
            'planned_quantity' => 1,
            'unit_id' => $unitId,
            'planned_weight_g' => 100,
            'planned_energy_kcal' => 250,
            'planned_nutrients' => ['energy_kcal' => 250],
        ])
        ->assertCreated()
        ->assertJsonPath('data.food_item_id', $foodId)
        ->assertJsonPath('data.recipe_id', null);
    $itemId = $created->json('data.plan_meal_item_id');

    $this->withToken($token)
        ->patchJson("/api/v1/member/plans/$planId/meals/$mealId/items/$itemId", [
            'planned_weight_g' => 120,
        ])
        ->assertOk()
        ->assertJsonPath('data.planned_weight_g', '120.0000');

    $this->withToken($token)
        ->deleteJson("/api/v1/member/plans/$planId/meals/$mealId/items/$itemId")
        ->assertNoContent();
});

it('rejects meal writes for a non-owned plan and invalid item targets', function () {
    [$owner] = planMealMemberToken();
    [, $token] = planMealMemberToken();
    $planId = planMealCreatePlan($owner->user_id);

    $this->withToken($token)
        ->getJson("/api/v1/member/plans/$planId/meals")
        ->assertNotFound();

    [$member, $ownedToken] = planMealMemberToken();
    $ownedPlanId = planMealCreatePlan($member->user_id);
    [$unitId] = planMealCreateItemFixtures();
    $mealId = DB::table('plan_meals')->insertGetId([
        'nutrition_plan_id' => $ownedPlanId,
        'scheduled_date' => '2026-12-24',
        'meal_type' => 'dinner',
        'sequence_no' => 1,
    ], 'plan_meal_id');

    auth()->forgetGuards();
    $this->withToken($ownedToken)
        ->postJson("/api/v1/member/plans/$ownedPlanId/meals/$mealId/items", [
            'planned_quantity' => 1,
            'unit_id' => $unitId,
            'planned_weight_g' => 100,
            'planned_energy_kcal' => 250,
        ])
        ->assertStatus(422);
});
