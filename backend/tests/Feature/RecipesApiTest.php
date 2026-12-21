<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function recipesToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function recipeFixture(): array
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_code' => 'RECIPE-'.uniqid(),
        'source_name' => 'Recipe test source',
        'publisher_type' => 'academic',
        'source_type' => 'food_database',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'Recipe '.uniqid(),
        'release_status' => 'draft',
    ], 'data_release_id');
    $dishId = DB::table('dishes')->insertGetId([
        'dish_code' => 'DISH_'.uniqid(),
        'name_ar' => 'طبق اختبار',
        'is_active' => true,
    ], 'dish_id');
    $foodId = DB::table('food_items')->insertGetId([
        'food_code' => 'FOOD_'.uniqid(),
        'name_ar' => 'صنف اختبار',
        'data_release_id' => $releaseId,
        'is_active' => true,
    ], 'food_item_id');
    $unit = DB::table('measurement_units')->first();
    if ($unit === null) {
        $baseCode = 'RECIPE_BASE_'.uniqid();
        DB::table('measurement_units')->insert([
            'unit_code' => $baseCode,
            'name_ar' => 'وحدة أساس',
            'symbol' => 'base',
            'dimension' => 'other',
            'factor_to_base' => 1,
            'base_unit_code' => $baseCode,
            'is_active' => true,
        ]);
        $unitId = DB::table('measurement_units')->where('unit_code', $baseCode)->value('unit_id');
    } else {
        $unitId = $unit->unit_id;
    }

    return [$releaseId, $dishId, $foodId, $unitId];
}

it('creates lists shows and updates draft recipes with ingredients', function () {
    $token = recipesToken();
    [$releaseId, $dishId, $foodId, $unitId] = recipeFixture();

    $created = $this->withToken($token)->postJson('/api/v1/staff/recipes', [
        'dish_id' => $dishId,
        'recipe_title_ar' => 'وصفة اختبار',
        'recipe_title_en' => 'Test recipe',
        'version_no' => 1,
        'yield_servings' => 2,
        'yield_weight_g' => 300,
        'data_release_id' => $releaseId,
        'ingredients' => [[
            'sequence_no' => 1,
            'food_item_id' => $foodId,
            'quantity' => 1,
            'unit_id' => $unitId,
            'weight_g' => 100,
            'food_state' => 'raw',
        ]],
    ]);
    $created->assertCreated()
        ->assertJsonPath('data.recipe_title_ar', 'وصفة اختبار')
        ->assertJsonPath('data.ingredients.0.sequence_no', 1);

    $recipeId = $created->json('data.recipe_id');
    $this->withToken($token)
        ->getJson("/api/v1/staff/recipes/$recipeId")
        ->assertOk()
        ->assertJsonPath('data.ingredients.0.food_item_id', $foodId);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/recipes/$recipeId", [
            'recipe_title_en' => 'Updated test recipe',
            'ingredients' => [
                [
                    'sequence_no' => 2,
                    'food_item_id' => $foodId,
                    'quantity' => 1,
                    'unit_id' => $unitId,
                    'weight_g' => 150,
                    'food_state' => 'cooked',
                ],
                [
                    'sequence_no' => 1,
                    'food_item_id' => $foodId,
                    'quantity' => 1,
                    'unit_id' => $unitId,
                    'weight_g' => 100,
                    'food_state' => 'raw',
                ],
            ],
        ])
        ->assertOk()
        ->assertJsonPath('data.recipe_title_en', 'Updated test recipe')
        ->assertJsonPath('data.ingredients.0.sequence_no', 1)
        ->assertJsonPath('data.ingredients.1.sequence_no', 2);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/recipes/$recipeId", ['dish_id' => $dishId])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('dish_id');
});

it('allows reviewers to read recipes but denies writes', function () {
    $token = recipesToken('reviewer');

    $this->withToken($token)
        ->getJson('/api/v1/staff/recipes')
        ->assertOk();

    $this->withToken($token)
        ->postJson('/api/v1/staff/recipes', [])
        ->assertForbidden();
});

it('rejects duplicate dish and version combinations', function () {
    $token = recipesToken();
    [$releaseId, $dishId, $foodId, $unitId] = recipeFixture();

    $payload = [
        'dish_id' => $dishId,
        'recipe_title_ar' => 'إصدار واحد',
        'version_no' => 1,
        'yield_servings' => 2,
        'data_release_id' => $releaseId,
        'ingredients' => [[
            'sequence_no' => 1,
            'food_item_id' => $foodId,
            'quantity' => 1,
            'unit_id' => $unitId,
            'weight_g' => 100,
            'food_state' => 'raw',
        ]],
    ];

    $this->withToken($token)->postJson('/api/v1/staff/recipes', $payload)
        ->assertCreated();
    $this->withToken($token)->postJson('/api/v1/staff/recipes', $payload)
        ->assertUnprocessable()
        ->assertJsonValidationErrors('version_no');
});

it('rejects duplicate recipe versions on update', function () {
    $token = recipesToken();
    [$releaseId, $dishId] = recipeFixture();

    $payload = [
        'dish_id' => $dishId,
        'recipe_title_ar' => 'وصفة إصدار',
        'yield_servings' => 2,
        'data_release_id' => $releaseId,
    ];
    $first = $this->withToken($token)->postJson('/api/v1/staff/recipes', $payload);
    $first->assertCreated();
    $second = $this->withToken($token)->postJson('/api/v1/staff/recipes', [
        ...$payload,
        'version_no' => 2,
    ]);
    $second->assertCreated();

    $this->withToken($token)
        ->patchJson('/api/v1/staff/recipes/'.$second->json('data.recipe_id'), [
            'version_no' => 1,
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('version_no');
});

it('rejects repeated ingredient sequence numbers', function () {
    $token = recipesToken();
    [$releaseId, $dishId, $foodId, $unitId] = recipeFixture();
    $ingredient = [
        'sequence_no' => 1,
        'food_item_id' => $foodId,
        'quantity' => 1,
        'unit_id' => $unitId,
        'weight_g' => 100,
        'food_state' => 'raw',
    ];

    $this->withToken($token)
        ->postJson('/api/v1/staff/recipes', [
            'dish_id' => $dishId,
            'recipe_title_ar' => 'ترتيب مكرر',
            'yield_servings' => 1,
            'data_release_id' => $releaseId,
            'ingredients' => [$ingredient, $ingredient],
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('ingredients.1.sequence_no');
});

it('applies dish and status filters to both localized search fields', function () {
    $token = recipesToken();
    [$releaseId, $dishId] = recipeFixture();
    $otherDishId = DB::table('dishes')->insertGetId([
        'dish_code' => 'DISH_'.uniqid(),
        'name_ar' => 'طبق آخر',
        'is_active' => true,
    ], 'dish_id');

    DB::table('recipes')->insert([
        'dish_id' => $otherDishId,
        'recipe_title_ar' => 'Needle recipe',
        'version_no' => 1,
        'yield_servings' => 1,
        'data_release_id' => $releaseId,
        'approval_status' => 'draft',
        'is_active' => true,
    ]);

    $this->withToken($token)
        ->getJson("/api/v1/staff/recipes?search=Needle&dish_id={$dishId}&approval_status=approved")
        ->assertOk()
        ->assertJsonCount(0, 'data');
});
