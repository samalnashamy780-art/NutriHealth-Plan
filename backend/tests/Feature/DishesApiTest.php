<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;

uses(RefreshDatabase::class);

function dishesEditorToken(): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);

    return $user->createToken('test')->plainTextToken;
}

it('creates, reads, updates and deletes dishes', function () {
    $token = dishesEditorToken();

    $create = $this->withToken($token)->postJson('/api/v1/staff/reference/dishes', [
        'dish_code' => 'RICE',
        'name_ar' => 'أرز',
        'name_en' => 'Rice',
    ]);
    $create->assertCreated()
        ->assertJsonPath('data.rating_count', 0)
        ->assertJsonPath('data.rating_sum', 0)
        ->assertJsonPath('data.rating_average', null);

    $dishId = $create->json('data.dish_id');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/dishes/{$dishId}", [
            'name_ar' => 'رز',
        ])
        ->assertOk()
        ->assertJsonPath('data.name_ar', 'رز');

    $this->withToken($token)
        ->deleteJson("/api/v1/staff/reference/dishes/{$dishId}")
        ->assertNoContent();
});

it('returns read-only rating aggregates and rejects aggregate writes', function () {
    $token = dishesEditorToken();
    $dishId = DB::table('dishes')->insertGetId([
        'dish_code' => 'RATED',
        'name_ar' => 'طبق مقيم',
        'rating_count' => 2,
        'rating_sum' => 9,
    ], 'dish_id');

    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/dishes/{$dishId}")
        ->assertOk()
        ->assertJsonPath('data.rating_count', 2)
        ->assertJsonPath('data.rating_sum', 9)
        ->assertJsonPath('data.rating_average', 4.5);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/dishes/{$dishId}", [
            'name_ar' => 'طبق',
            'rating_sum' => 10,
        ])
        ->assertUnprocessable();
});

it('blocks dish deletion when recipes reference it', function () {
    $token = dishesEditorToken();
    $dishId = DB::table('dishes')->insertGetId([
        'name_ar' => 'طبق مرتبط',
    ], 'dish_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Dish API source',
        'source_code' => 'DISH-API-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    DB::table('recipes')->insert([
        'dish_id' => $dishId,
        'recipe_title_ar' => 'وصفة',
        'data_release_id' => $releaseId,
    ]);

    $this->withToken($token)
        ->deleteJson("/api/v1/staff/reference/dishes/{$dishId}")
        ->assertConflict();
});

it('enforces dish role permissions', function () {
    $reviewer = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'reviewer',
    ]);

    $this->withToken($reviewer->createToken('test')->plainTextToken)
        ->getJson('/api/v1/staff/reference/dishes')
        ->assertOk();

    $this->withToken($reviewer->createToken('test')->plainTextToken)
        ->postJson('/api/v1/staff/reference/dishes', [
            'name_ar' => 'طبق ممنوع',
        ])
        ->assertForbidden();
});
