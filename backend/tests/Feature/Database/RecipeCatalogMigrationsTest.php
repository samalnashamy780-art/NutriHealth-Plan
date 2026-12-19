<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('creates dishes and versioned recipes with valid yields and release lineage', function () {
    expect(Schema::hasTable('dishes'))->toBeTrue();
    expect(Schema::hasTable('recipes'))->toBeTrue();

    DB::table('dishes')->insert([
        'name_ar' => 'طبق دون رمز 1',
    ]);
    DB::table('dishes')->insert([
        'name_ar' => 'طبق دون رمز 2',
    ]);

    $dishId = DB::table('dishes')->insertGetId([
        'dish_code' => 'RICE-DISH',
        'name_ar' => 'طبق أرز',
        'rating_count' => 2,
        'rating_sum' => 9,
    ], 'dish_id');
    expect(DB::table('dishes')->where('dish_id', $dishId)->value('rating_sum'))->toBe(9);
    expect(fn () => DB::table('dishes')->insert([
        'dish_code' => 'INVALID-RATING',
        'name_ar' => 'طبق تقييم غير صالح',
        'rating_count' => 2,
        'rating_sum' => 11,
    ]))->toThrow(QueryException::class);
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Recipe source',
        'source_code' => 'RECIPE-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');

    $recipeId = DB::table('recipes')->insertGetId([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'وصفة أرز',
        'data_release_id' => $releaseId,
    ], 'recipe_id');

    expect(DB::table('recipes')
        ->where('recipe_id', $recipeId)
        ->value('approval_status'))->toBe('draft');

    DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'وصفة أرز - إصدار 2',
        'version_no' => 2,
        'yield_servings' => 2,
        'data_release_id' => $releaseId,
    ]);

    expect(fn () => DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'نسخة مكررة',
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'إصدار غير صالح',
        'version_no' => 0,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'حصص غير صالحة',
        'yield_servings' => 0,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'وزن غير صالح',
        'yield_weight_g' => 0,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'حالة غير صالحة',
        'approval_status' => 'published',
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'إصدار بيانات مفقود',
        'data_release_id' => $releaseId + 1000,
    ]))->toThrow(QueryException::class);
});

it('enforces positive ordered recipe ingredients and cascades them when a recipe is deleted', function () {
    expect(Schema::hasTable('recipe_ingredients'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'kg',
        'name_ar' => 'كيلوجرام',
        'symbol' => 'kg',
        'dimension' => 'mass',
        'base_unit_code' => 'kg',
    ], 'unit_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Ingredient recipe source',
        'source_code' => 'INGREDIENT-RECIPE-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'بطاطس',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
    $dishId = DB::table('dishes')->insertGetId([
        'name_ar' => 'طبق بطاطس',
    ], 'dish_id');
    $recipeId = DB::table('recipes')->insertGetId([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'بطاطس مخبوزة',
        'data_release_id' => $releaseId,
    ], 'recipe_id');

    $ingredientId = DB::table('recipe_ingredients')->insertGetId([
        'recipe_id' => $recipeId,
        'sequence_no' => 1,
        'food_item_id' => $foodId,
        'quantity' => 0.2,
        'unit_id' => $unitId,
        'weight_g' => 200,
    ], 'recipe_ingredient_id');

    expect(DB::table('recipe_ingredients')
        ->where('recipe_ingredient_id', $ingredientId)
        ->value('food_state'))->toBe('raw');

    expect(fn () => DB::table('recipe_ingredients')->insert([
        'recipe_id' => $recipeId,
        'sequence_no' => 1,
        'food_item_id' => $foodId,
        'quantity' => 0.3,
        'unit_id' => $unitId,
        'weight_g' => 300,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipe_ingredients')->insert([
        'recipe_id' => $recipeId,
        'sequence_no' => 0,
        'food_item_id' => $foodId,
        'quantity' => 0.3,
        'unit_id' => $unitId,
        'weight_g' => 300,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipe_ingredients')->insert([
        'recipe_id' => $recipeId,
        'sequence_no' => 2,
        'food_item_id' => $foodId,
        'quantity' => 0,
        'unit_id' => $unitId,
        'weight_g' => 300,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipe_ingredients')->insert([
        'recipe_id' => $recipeId,
        'sequence_no' => 2,
        'food_item_id' => $foodId,
        'quantity' => 0.3,
        'unit_id' => $unitId,
        'weight_g' => 0,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipe_ingredients')->insert([
        'recipe_id' => $recipeId,
        'sequence_no' => 2,
        'food_item_id' => $foodId,
        'quantity' => 0.3,
        'unit_id' => $unitId,
        'weight_g' => 300,
        'food_state' => 'boiled',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('recipe_ingredients')->insert([
        'recipe_id' => $recipeId,
        'sequence_no' => 2,
        'food_item_id' => $foodId,
        'quantity' => 0.3,
        'unit_id' => $unitId + 1000,
        'weight_g' => 300,
    ]))->toThrow(QueryException::class);

    DB::table('recipes')->where('recipe_id', $recipeId)->delete();

    expect(DB::table('recipe_ingredients')
        ->where('recipe_id', $recipeId)
        ->count())->toBe(0);
});
