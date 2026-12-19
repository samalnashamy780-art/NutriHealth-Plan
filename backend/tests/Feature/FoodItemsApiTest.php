<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function foodItemsEditorToken(): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);

    return $user->createToken('test')->plainTextToken;
}

function foodItemsRelease(string $status = 'draft'): int
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food item API test source',
        'source_code' => 'FOOD-ITEM-TEST-'.fake()->unique()->uuid(),
    ], 'data_source_id');

    return DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'test-'.fake()->unique()->bothify('####'),
        'release_status' => $status,
        'published_at' => $status === 'published' ? now() : null,
    ], 'data_release_id');
}

it('creates lists and updates food items within a draft release', function () {
    $token = foodItemsEditorToken();
    $releaseId = foodItemsRelease();
    $foodCode = 'TEST-APPLE-'.fake()->unique()->bothify('????##');
    $groupId = DB::table('food_groups')->insertGetId([
        'group_code' => 'TEST-PLANTS-'.fake()->unique()->bothify('????##'),
        'name_ar' => 'مجموعة اختبارية',
        'name_en' => 'Test group',
    ], 'food_group_id');

    $created = $this->withToken($token)->postJson('/api/v1/staff/reference/food-items', [
        'food_code' => $foodCode,
        'name_ar' => 'تفاحة اختبارية',
        'name_en' => 'Test apple',
        'food_group_id' => $groupId,
        'description' => 'Synthetic API fixture; not a nutrition fact.',
        'data_release_id' => $releaseId,
    ]);
    $created->assertCreated()
        ->assertJsonPath('data.food_code', $foodCode)
        ->assertJsonPath('data.food_group.name_ar', 'مجموعة اختبارية')
        ->assertJsonPath('data.data_release.release_status', 'draft');

    $foodItemId = $created->json('data.food_item_id');
    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/food-items?search='.$foodCode.'&food_group_id='.$groupId)
        ->assertOk()
        ->assertJsonPath('data.0.food_item_id', $foodItemId)
        ->assertJsonPath('meta.total', 1);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/food-items/{$foodItemId}", [
            'name_ar' => 'اسم اختباري محدث',
            'is_active' => false,
        ])
        ->assertOk()
        ->assertJsonPath('data.name_ar', 'اسم اختباري محدث')
        ->assertJsonPath('data.is_active', false)
        ->assertJsonPath('data.data_release_id', $releaseId);

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/food-items/{$foodItemId}", [
            'data_release_id' => $releaseId,
        ])
        ->assertUnprocessable();
});

it('provides food groups and draft releases as editor lookups', function () {
    $token = foodItemsEditorToken();
    $draftReleaseId = foodItemsRelease();
    $approvedReleaseId = foodItemsRelease('approved');
    $groupId = DB::table('food_groups')->insertGetId([
        'group_code' => 'LOOKUP-GROUP-'.fake()->unique()->bothify('????##'),
        'name_ar' => 'مجموعة القوائم',
    ], 'food_group_id');

    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/food-items/lookups')
        ->assertOk()
        ->assertJsonFragment(['data_release_id' => $draftReleaseId])
        ->assertJsonMissing(['data_release_id' => $approvedReleaseId])
        ->assertJsonFragment(['food_group_id' => $groupId]);
});

it('rejects writes to non-draft releases', function () {
    $releaseId = foodItemsRelease('approved');
    $itemId = DB::table('food_items')->insertGetId([
        'name_ar' => 'عنصر معتمد',
        'data_release_id' => $releaseId,
    ], 'food_item_id');

    $editorToken = foodItemsEditorToken();
    $this->withToken($editorToken)
        ->postJson('/api/v1/staff/reference/food-items', [
            'name_ar' => 'عنصر جديد',
            'data_release_id' => $releaseId,
        ])
        ->assertUnprocessable();
    $this->withToken($editorToken)
        ->patchJson("/api/v1/staff/reference/food-items/{$itemId}", ['name_ar' => 'تعديل مرفوض'])
        ->assertConflict()
        ->assertJsonPath('code', 'food_item_release_not_draft');
});

it('allows reviewers to read food items but denies writes', function () {
    $reviewer = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'reviewer',
    ]);
    $reviewerToken = $reviewer->createToken('test')->plainTextToken;

    $this->postJson('/api/v1/staff/reference/food-items')
        ->assertUnauthorized();
    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/reference/food-items')
        ->assertOk();
    $this->withToken($reviewerToken)
        ->postJson('/api/v1/staff/reference/food-items')
        ->assertForbidden();
});
