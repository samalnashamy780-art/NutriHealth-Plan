<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('validates nutrition plan dates, objectives, status, and cascaded meals', function () {
    expect(Schema::hasTable('nutrition_plans'))->toBeTrue();
    expect(Schema::hasTable('plan_meals'))->toBeTrue();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Plan User',
        'email' => 'plan-user@example.test',
        'password_hash' => 'test-hash',
    ], 'user_id');
    $planId = DB::table('nutrition_plans')->insertGetId([
        'user_id' => $userId,
        'plan_name' => 'خطة تجريبية',
        'plan_objective' => 'balanced',
        'start_date' => '2026-12-01',
        'end_date' => '2026-12-31',
    ], 'nutrition_plan_id');

    expect(DB::table('nutrition_plans')
        ->where('nutrition_plan_id', $planId)
        ->value('plan_status'))->toBe('draft');

    $mealId = DB::table('plan_meals')->insertGetId([
        'nutrition_plan_id' => $planId,
        'scheduled_date' => '2026-12-01',
        'meal_type' => 'breakfast',
    ], 'plan_meal_id');

    expect(fn () => DB::table('nutrition_plans')->insert([
        'user_id' => $userId,
        'plan_name' => 'فترة غير صالحة',
        'plan_objective' => 'balanced',
        'start_date' => '2026-12-31',
        'end_date' => '2026-12-01',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrition_plans')->insert([
        'user_id' => $userId,
        'plan_name' => 'هدف غير صالح',
        'plan_objective' => 'fast',
        'start_date' => '2026-12-01',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meals')->insert([
        'nutrition_plan_id' => $planId,
        'scheduled_date' => '2026-12-01',
        'meal_type' => 'breakfast',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meals')->insert([
        'nutrition_plan_id' => $planId,
        'scheduled_date' => '2026-12-01',
        'meal_type' => 'midnight_snack',
    ]))->toThrow(QueryException::class);

    DB::table('nutrition_plans')->where('nutrition_plan_id', $planId)->delete();

    expect(DB::table('plan_meals')->where('plan_meal_id', $mealId)->count())->toBe(0);
});

it('enforces plan item targets, positive quantities, and consumption measurement rules', function () {
    expect(Schema::hasTable('plan_meal_items'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'g',
    ], 'unit_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Plan item source',
        'source_code' => 'PLAN-ITEM-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'تفاح',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Meal User',
        'email' => 'meal-user@example.test',
        'password_hash' => 'test-hash',
    ], 'user_id');
    $planId = DB::table('nutrition_plans')->insertGetId([
        'user_id' => $userId,
        'plan_name' => 'خطة الوجبة',
        'plan_objective' => 'maintain',
        'start_date' => '2026-12-01',
    ], 'nutrition_plan_id');
    $mealId = DB::table('plan_meals')->insertGetId([
        'nutrition_plan_id' => $planId,
        'scheduled_date' => '2026-12-01',
        'meal_type' => 'lunch',
    ], 'plan_meal_id');

    $itemId = DB::table('plan_meal_items')->insertGetId([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'planned_quantity' => 150,
        'unit_id' => $unitId,
        'planned_weight_g' => 150,
        'planned_energy_kcal' => 78,
    ], 'plan_meal_item_id');

    expect(DB::table('plan_meal_items')
        ->where('plan_meal_item_id', $itemId)
        ->value('planned_nutrients'))->toBe('{}');

    $nutrientItemId = DB::table('plan_meal_items')->insertGetId([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'planned_quantity' => 150,
        'unit_id' => $unitId,
        'planned_weight_g' => 150,
        'planned_energy_kcal' => 78,
        'planned_nutrients' => json_encode(['PROTEIN_G' => 12.5], JSON_THROW_ON_ERROR),
    ], 'plan_meal_item_id');

    expect(json_decode(
        DB::table('plan_meal_items')
            ->where('plan_meal_item_id', $nutrientItemId)
            ->value('planned_nutrients'),
        true,
        512,
        JSON_THROW_ON_ERROR,
    ))->toBe(['PROTEIN_G' => 12.5]);

    expect(fn () => DB::table('plan_meal_items')->insert([
        'plan_meal_id' => $mealId,
        'planned_quantity' => 1,
        'unit_id' => $unitId,
        'planned_weight_g' => 1,
        'planned_energy_kcal' => 0,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meal_items')->insert([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'recipe_id' => 1,
        'planned_quantity' => 1,
        'unit_id' => $unitId,
        'planned_weight_g' => 1,
        'planned_energy_kcal' => 0,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meal_items')->insert([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'planned_quantity' => 0,
        'unit_id' => $unitId,
        'planned_weight_g' => 1,
        'planned_energy_kcal' => 0,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meal_items')->insert([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'planned_quantity' => 1,
        'unit_id' => $unitId,
        'planned_weight_g' => 1,
        'planned_energy_kcal' => 0,
        'consumption_status' => 'partial',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meal_items')->insert([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'planned_quantity' => 1,
        'unit_id' => $unitId,
        'planned_weight_g' => 1,
        'planned_energy_kcal' => 0,
        'actual_food_item_id' => $foodId,
        'consumption_status' => 'consumed',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('plan_meal_items')->insert([
        'plan_meal_id' => $mealId,
        'food_item_id' => $foodId,
        'planned_quantity' => 1,
        'unit_id' => $unitId,
        'planned_weight_g' => 1,
        'planned_energy_kcal' => 0,
        'consumption_status' => 'skipped',
        'consumed_at' => '2026-12-01 12:00:00',
    ]))->toThrow(QueryException::class);

    DB::table('plan_meals')->where('plan_meal_id', $mealId)->delete();

    expect(DB::table('plan_meal_items')->where('plan_meal_item_id', $itemId)->count())->toBe(0);
});
