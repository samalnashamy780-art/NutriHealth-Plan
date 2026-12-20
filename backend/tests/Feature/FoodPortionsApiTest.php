<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function foodPortionsEditorToken(): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);

    return $user->createToken('test')->plainTextToken;
}

function foodPortionsTestRelease(string $status = 'draft'): int
{
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food portion API test source',
        'source_code' => 'PORTION-TEST-'.fake()->unique()->uuid(),
    ], 'data_source_id');

    return DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => 'portion-test-'.fake()->unique()->bothify('####'),
        'release_status' => $status,
        'published_at' => $status === 'published' ? now() : null,
    ], 'data_release_id');
}

function foodPortionsTestUnit(): int
{
    return DB::table('measurement_units')->insertGetId([
        'unit_code' => 'g',
        'name_ar' => 'غرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'g',
    ], 'unit_id');
}

function foodPortionsTestItem(int $releaseId, string $releaseStatus = 'draft'): int
{
    if ($releaseStatus !== 'draft') {
        DB::table('data_releases')
            ->where('data_release_id', $releaseId)
            ->update(['release_status' => $releaseStatus]);
    }

    return DB::table('food_items')->insertGetId([
        'name_ar' => 'عنصر اختبار الحصص',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
}

function foodPortionsPayload(int $unitId, array $overrides = []): array
{
    return array_merge([
        'unit_id' => $unitId,
        'portion_label_ar' => 'حصة اختبارية',
        'portion_label_en' => 'Test portion',
        'portion_quantity' => 1,
        'food_state' => 'raw',
        'grams_equivalent' => 100,
        'is_default' => false,
    ], $overrides);
}

it('lists and creates food portions with their measurement unit and parent release', function () {
    $token = foodPortionsEditorToken();
    $releaseId = foodPortionsTestRelease();
    $foodItemId = foodPortionsTestItem($releaseId);
    $unitId = foodPortionsTestUnit();

    $created = $this->withToken($token)->postJson(
        "/api/v1/staff/reference/food-items/{$foodItemId}/portions",
        foodPortionsPayload($unitId, ['is_default' => true]),
    );
    $created->assertCreated()
        ->assertJsonPath('data.food_item_id', $foodItemId)
        ->assertJsonPath('data.unit_id', $unitId)
        ->assertJsonPath('data.measurement_unit.symbol', 'g')
        ->assertJsonPath('data.portion_quantity', '1.0000')
        ->assertJsonPath('data.data_release_id', $releaseId)
        ->assertJsonPath('data.is_default', true);

    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/food-items/lookups')
        ->assertOk()
        ->assertJsonPath('data.measurement_units.0.unit_id', $unitId);

    $portionId = $created->json('data.food_portion_id');
    $auditEvent = DB::table('data_audit_events')
        ->where('entity_type', 'food_portions')
        ->where('entity_id', $portionId)
        ->first();
    expect($auditEvent->event_type)->toBe('change');
    expect($auditEvent->action_name)->toBe('create');
    expect($auditEvent->actor_user_id)->not->toBeNull();
    expect(json_decode($auditEvent->new_data, true)['data_release_id'])->toBe($releaseId);
    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/food-items/{$foodItemId}/portions")
        ->assertOk()
        ->assertJsonPath('data.0.food_portion_id', $portionId);
    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/food-items/{$foodItemId}/portions/{$portionId}")
        ->assertOk()
        ->assertJsonPath('data.portion_label_en', 'Test portion');
});

it('updates portion details and atomically moves the default marker', function () {
    $token = foodPortionsEditorToken();
    $releaseId = foodPortionsTestRelease();
    $foodItemId = foodPortionsTestItem($releaseId);
    $unitId = foodPortionsTestUnit();
    $firstId = DB::table('food_portions')->insertGetId([
        ...foodPortionsPayload($unitId, ['is_default' => true]),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_portion_id');
    $secondId = DB::table('food_portions')->insertGetId([
        ...foodPortionsPayload($unitId, [
            'portion_quantity' => 2,
            'portion_label_ar' => 'حصتان',
        ]),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_portion_id');

    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/portions/{$secondId}",
            ['portion_label_ar' => 'حصة محدثة'],
        )
        ->assertOk()
        ->assertJsonPath('data.portion_label_ar', 'حصة محدثة');
    $this->withToken($token)
        ->postJson("/api/v1/staff/reference/food-items/{$foodItemId}/portions/{$secondId}/default")
        ->assertOk()
        ->assertJsonPath('data.is_default', true);

    expect(DB::table('food_portions')->where('food_portion_id', $firstId)->value('is_default'))->toBe(0);
    expect(DB::table('food_portions')->where('food_portion_id', $secondId)->value('is_default'))->toBe(1);
    expect(DB::table('data_audit_events')
        ->where('entity_type', 'food_portions')
        ->where('entity_id', $firstId)
        ->where('action_name', 'update')
        ->count())->toBe(1);
    expect(DB::table('data_audit_events')
        ->where('entity_type', 'food_portions')
        ->where('entity_id', $secondId)
        ->where('action_name', 'update')
        ->count())->toBe(2);
    $secondAuditEvents = DB::table('data_audit_events')
        ->where('entity_type', 'food_portions')
        ->where('entity_id', $secondId)
        ->where('action_name', 'update')
        ->orderBy('audit_event_id')
        ->get();
    expect(json_decode($secondAuditEvents[0]->old_data, true)['portion_label_ar'])->toBe('حصتان');
    expect(json_decode($secondAuditEvents[0]->new_data, true)['portion_label_ar'])->toBe('حصة محدثة');
    expect(json_decode($secondAuditEvents[1]->old_data, true)['is_default'])->toBe(false);
    expect(json_decode($secondAuditEvents[1]->new_data, true)['is_default'])->toBe(true);
});

it('validates portion state, positive gram conversion and immutable release ownership', function () {
    $token = foodPortionsEditorToken();
    $releaseId = foodPortionsTestRelease();
    $foodItemId = foodPortionsTestItem($releaseId);
    $unitId = foodPortionsTestUnit();

    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/portions",
            foodPortionsPayload($unitId, ['food_state' => 'boiled']),
        )
        ->assertUnprocessable()
        ->assertJsonValidationErrors('food_state');
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/portions",
            foodPortionsPayload($unitId, ['grams_equivalent' => 0]),
        )
        ->assertUnprocessable()
        ->assertJsonValidationErrors('grams_equivalent');
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/portions",
            foodPortionsPayload($unitId, ['data_release_id' => $releaseId]),
        )
        ->assertUnprocessable()
        ->assertJsonValidationErrors('data_release_id');

    $duplicate = foodPortionsPayload($unitId);
    $this->withToken($token)->postJson(
        "/api/v1/staff/reference/food-items/{$foodItemId}/portions",
        $duplicate,
    )->assertCreated();
    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/portions",
            $duplicate,
        )
        ->assertUnprocessable()
        ->assertJsonValidationErrors('portion_quantity');
});

it('validates the portion uniqueness tuple when only its food state changes', function () {
    $token = foodPortionsEditorToken();
    $releaseId = foodPortionsTestRelease();
    $foodItemId = foodPortionsTestItem($releaseId);
    $unitId = foodPortionsTestUnit();
    DB::table('food_portions')->insert([
        ...foodPortionsPayload($unitId),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ]);
    $portionId = DB::table('food_portions')->insertGetId([
        ...foodPortionsPayload($unitId, ['food_state' => 'cooked']),
        'food_item_id' => $foodItemId,
        'data_release_id' => $releaseId,
    ], 'food_portion_id');

    $this->withToken($token)
        ->patchJson(
            "/api/v1/staff/reference/food-items/{$foodItemId}/portions/{$portionId}",
            ['food_state' => 'raw'],
        )
        ->assertUnprocessable()
        ->assertJsonValidationErrors('portion_quantity');

    expect(DB::table('food_portions')->where('food_portion_id', $portionId)->value('food_state'))
        ->toBe('cooked');
    expect(DB::table('data_audit_events')
        ->where('entity_type', 'food_portions')
        ->where('entity_id', $portionId)
        ->count())->toBe(0);
});

it('rejects portion writes on non-draft items and hides portions belonging to other items', function () {
    $token = foodPortionsEditorToken();
    $publishedReleaseId = foodPortionsTestRelease('published');
    $publishedFoodItemId = foodPortionsTestItem($publishedReleaseId, 'published');
    $unitId = foodPortionsTestUnit();
    $draftReleaseId = foodPortionsTestRelease();
    $draftFoodItemId = foodPortionsTestItem($draftReleaseId);
    $portionId = DB::table('food_portions')->insertGetId([
        ...foodPortionsPayload($unitId),
        'food_item_id' => $draftFoodItemId,
        'data_release_id' => $draftReleaseId,
    ], 'food_portion_id');

    $this->withToken($token)
        ->postJson(
            "/api/v1/staff/reference/food-items/{$publishedFoodItemId}/portions",
            foodPortionsPayload($unitId),
        )
        ->assertConflict()
        ->assertJsonPath('code', 'food_item_release_not_draft');
    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/food-items/{$publishedFoodItemId}/portions/{$portionId}")
        ->assertNotFound();
    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/food-items/999999999/portions')
        ->assertNotFound();
});
