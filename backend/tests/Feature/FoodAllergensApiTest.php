<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function foodAllergensEditorToken(string $role = 'data_editor'): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

function foodAllergensTestRelease(string $status = 'draft'): int
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food allergen API test source',
        'source_code' => 'FOOD-ALLERGEN-'.fake()->unique()->uuid(),
    ], 'data_source_id');

    return DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'food-allergen-test-'.fake()->unique()->bothify('####'),
        'release_status' => $status,
        'published_at' => $status === 'published' ? now() : null,
    ], 'data_release_id');
}

function foodAllergensTestItem(int $releaseId): int
{
    return DB::table('food_items')->insertGetId([
        'name_ar' => 'عنصر اختبار مسببات الحساسية',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
}

function foodAllergensTestAllergen(bool $active = true): int
{
    return DB::table('allergens')->insertGetId([
        'allergen_code' => 'TEST_ALLERGEN_'.fake()->unique()->numerify('######'),
        'name_ar' => 'مسبب حساسية اختباري',
        'name_en' => 'Test allergen',
        'is_active' => $active,
    ], 'allergen_id');
}

function foodAllergensPayload(int $allergenId, array $overrides = []): array
{
    return array_merge([
        'allergen_id' => $allergenId,
        'presence_type' => 'contains',
        'notes' => 'Verified test note.',
    ], $overrides);
}

it('creates and lists allergen links with inherited source lineage and audit history', function () {
    $token = foodAllergensEditorToken();
    $releaseId = foodAllergensTestRelease();
    $foodItemId = foodAllergensTestItem($releaseId);
    $allergenId = foodAllergensTestAllergen();
    $path = "/api/v1/staff/reference/food-items/{$foodItemId}/allergens";

    $created = $this->withToken($token)->postJson(
        $path,
        foodAllergensPayload($allergenId, ['presence_type' => 'may_contain']),
    );
    $created->assertCreated()
        ->assertJsonPath('data.food_item_id', $foodItemId)
        ->assertJsonPath('data.allergen_id', $allergenId)
        ->assertJsonPath('data.allergen.name_en', 'Test allergen')
        ->assertJsonPath('data.presence_type', 'may_contain')
        ->assertJsonPath('data.data_release_id', $releaseId)
        ->assertJsonPath(
            'data.data_release.data_source.source_name',
            'Food allergen API test source',
        )
        ->assertJsonPath('data.notes', 'Verified test note.');

    $linkId = $created->json('data.food_allergen_id');
    $auditEvent = DB::table('data_audit_events')
        ->where('entity_type', 'food_allergens')
        ->where('entity_id', $linkId)
        ->first();
    expect($auditEvent->event_type)->toBe('change');
    expect($auditEvent->action_name)->toBe('create');
    expect($auditEvent->actor_user_id)->not->toBeNull();
    expect(json_decode($auditEvent->new_data, true)['data_release_id'])->toBe($releaseId);

    $this->withToken($token)
        ->getJson($path)
        ->assertOk()
        ->assertJsonPath('data.0.food_allergen_id', $linkId);
    $this->withToken($token)
        ->getJson("{$path}/{$linkId}")
        ->assertOk()
        ->assertJsonPath('data.presence_type', 'may_contain');

    $otherFoodItemId = foodAllergensTestItem($releaseId);
    $this->withToken($token)
        ->getJson(
            "/api/v1/staff/reference/food-items/{$otherFoodItemId}/allergens/{$linkId}",
        )
        ->assertNotFound();
});

it('updates and removes allergen links with audited snapshots', function () {
    $token = foodAllergensEditorToken();
    $releaseId = foodAllergensTestRelease();
    $foodItemId = foodAllergensTestItem($releaseId);
    $allergenId = foodAllergensTestAllergen();
    $linkId = DB::table('food_allergens')->insertGetId([
        ...foodAllergensPayload($allergenId),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_allergen_id');
    $path = "/api/v1/staff/reference/food-items/{$foodItemId}/allergens/{$linkId}";

    $this->withToken($token)
        ->patchJson($path, [
            'presence_type' => 'derived_from',
            'notes' => 'Updated test note.',
        ])
        ->assertOk()
        ->assertJsonPath('data.presence_type', 'derived_from')
        ->assertJsonPath('data.notes', 'Updated test note.');

    $updateAudit = DB::table('data_audit_events')
        ->where('entity_type', 'food_allergens')
        ->where('entity_id', $linkId)
        ->where('action_name', 'update')
        ->first();
    expect(json_decode($updateAudit->old_data, true)['presence_type'])->toBe('contains');
    expect(json_decode($updateAudit->new_data, true)['presence_type'])->toBe('derived_from');

    $this->withToken($token)->deleteJson($path)->assertNoContent();
    expect(DB::table('food_allergens')->where('food_allergen_id', $linkId)->exists())
        ->toBeFalse();
    expect(DB::table('data_audit_events')
        ->where('entity_type', 'food_allergens')
        ->where('entity_id', $linkId)
        ->where('action_name', 'delete')
        ->exists())->toBeTrue();
});

it('validates allergen status, duplicate links, and server-owned release lineage', function () {
    $token = foodAllergensEditorToken();
    $releaseId = foodAllergensTestRelease();
    $foodItemId = foodAllergensTestItem($releaseId);
    $activeAllergenId = foodAllergensTestAllergen();
    $inactiveAllergenId = foodAllergensTestAllergen(active: false);
    $path = "/api/v1/staff/reference/food-items/{$foodItemId}/allergens";

    $this->withToken($token)
        ->postJson($path, foodAllergensPayload($inactiveAllergenId))
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson($path, foodAllergensPayload($activeAllergenId, [
            'presence_type' => 'absent',
        ]))
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson($path, foodAllergensPayload($activeAllergenId, [
            'data_release_id' => $releaseId,
        ]))
        ->assertUnprocessable();
    $this->withToken($token)
        ->postJson($path, foodAllergensPayload($activeAllergenId))
        ->assertCreated();
    $this->withToken($token)
        ->postJson($path, foodAllergensPayload($activeAllergenId))
        ->assertUnprocessable();

    DB::table('data_releases')
        ->where('data_release_id', $releaseId)
        ->update(['release_status' => 'approved']);
    $this->withToken($token)
        ->postJson($path, foodAllergensPayload(foodAllergensTestAllergen()))
        ->assertConflict()
        ->assertJsonPath('code', 'food_item_release_not_draft');
});

it('allows reviewers to read allergen links but denies mutations', function () {
    $releaseId = foodAllergensTestRelease();
    $foodItemId = foodAllergensTestItem($releaseId);
    $allergenId = foodAllergensTestAllergen();
    $reviewerToken = foodAllergensEditorToken('reviewer');
    $path = "/api/v1/staff/reference/food-items/{$foodItemId}/allergens";

    $this->withToken($reviewerToken)->getJson($path)->assertOk();
    $this->withToken($reviewerToken)
        ->postJson($path, foodAllergensPayload($allergenId))
        ->assertForbidden();
});

it('allows an existing inactive allergen to remain selected while its link is edited', function () {
    $token = foodAllergensEditorToken();
    $releaseId = foodAllergensTestRelease();
    $foodItemId = foodAllergensTestItem($releaseId);
    $allergenId = foodAllergensTestAllergen(active: false);
    $linkId = DB::table('food_allergens')->insertGetId([
        ...foodAllergensPayload($allergenId),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_allergen_id');

    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/allergens/{$linkId}",
            [
                'allergen_id' => $allergenId,
                'notes' => 'Updated without changing the inactive allergen.',
            ],
        )
        ->assertOk()
        ->assertJsonPath('data.allergen_id', $allergenId)
        ->assertJsonPath(
            'data.notes',
            'Updated without changing the inactive allergen.',
        );
});
