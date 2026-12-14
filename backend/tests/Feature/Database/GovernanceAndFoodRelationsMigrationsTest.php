<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('preserves audit event shape, actor, and release rules', function () {
    expect(Schema::hasTable('data_audit_events'))->toBeTrue();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Audit Actor',
        'email' => 'audit-actor@example.test',
        'password_hash' => 'test-hash',
    ], 'user_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Audit source',
        'source_code' => 'AUDIT-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');

    DB::table('data_audit_events')->insert([
        'event_type' => 'import',
        'data_release_id' => $releaseId,
        'actor_user_id' => $userId,
    ]);
    DB::table('data_audit_events')->insert([
        'event_type' => 'change',
        'actor_user_id' => $userId,
        'entity_type' => 'food_items',
        'entity_id' => 42,
        'action_name' => 'update',
        'old_data' => json_encode(['name_ar' => 'قديم']),
        'new_data' => json_encode(['name_ar' => 'جديد']),
    ]);
    DB::table('data_audit_events')->insert([
        'event_type' => 'review',
        'data_release_id' => $releaseId,
        'actor_user_id' => $userId,
        'review_decision' => 'approved',
    ]);

    expect(fn () => DB::table('data_audit_events')->insert([
        'event_type' => 'import',
        'actor_user_id' => $userId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_audit_events')->insert([
        'event_type' => 'review',
        'data_release_id' => $releaseId,
        'actor_user_id' => $userId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_audit_events')->insert([
        'event_type' => 'change',
        'actor_user_id' => $userId,
        'entity_type' => 'food_items',
        'action_name' => 'delete',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_audit_events')->insert([
        'event_type' => 'publish',
        'data_release_id' => $releaseId,
        'actor_user_id' => $userId,
        'entity_type' => 'unknown_table',
        'entity_id' => 1,
    ]))->toThrow(QueryException::class);
});

it('enforces food allergen presence, release uniqueness, and food deletion cleanup', function () {
    expect(Schema::hasTable('food_allergens'))->toBeTrue();

    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food allergen source',
        'source_code' => 'FOOD-ALLERGEN-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'قمح',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
    $allergenId = DB::table('allergens')->insertGetId([
        'name_ar' => 'غلوتين',
    ], 'allergen_id');

    DB::table('food_allergens')->insert([
        'food_item_id' => $foodId,
        'allergen_id' => $allergenId,
        'presence_type' => 'contains',
        'data_release_id' => $releaseId,
    ]);
    DB::table('food_allergens')->insert([
        'food_item_id' => $foodId,
        'allergen_id' => $allergenId,
        'presence_type' => 'may_contain',
        'data_release_id' => $releaseId,
    ]);

    expect(fn () => DB::table('food_allergens')->insert([
        'food_item_id' => $foodId,
        'allergen_id' => $allergenId,
        'presence_type' => 'contains',
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_allergens')->insert([
        'food_item_id' => $foodId,
        'allergen_id' => $allergenId,
        'presence_type' => 'unknown',
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    DB::table('food_items')->where('food_item_id', $foodId)->delete();

    expect(DB::table('food_allergens')->where('food_item_id', $foodId)->count())->toBe(0);
});

it('requires one user food preference target and permits unique food and dish choices', function () {
    expect(Schema::hasTable('user_food_preferences'))->toBeTrue();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Preference User',
        'email' => 'preference-user@example.test',
        'password_hash' => 'test-hash',
    ], 'user_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Preference source',
        'source_code' => 'PREFERENCE-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'تفاح',
        'data_release_id' => $releaseId,
    ], 'food_item_id');
    $dishId = DB::table('dishes')->insertGetId([
        'name_ar' => 'سلطة فواكه',
    ], 'dish_id');

    DB::table('user_food_preferences')->insert([
        'user_id' => $userId,
        'food_item_id' => $foodId,
        'preference_type' => 'like',
    ]);
    DB::table('user_food_preferences')->insert([
        'user_id' => $userId,
        'dish_id' => $dishId,
        'preference_type' => 'avoid',
    ]);

    expect(fn () => DB::table('user_food_preferences')->insert([
        'user_id' => $userId,
        'preference_type' => 'like',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('user_food_preferences')->insert([
        'user_id' => $userId,
        'food_item_id' => $foodId,
        'dish_id' => $dishId,
        'preference_type' => 'like',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('user_food_preferences')->insert([
        'user_id' => $userId,
        'food_item_id' => $foodId,
        'preference_type' => 'favorite',
    ]))->toThrow(QueryException::class);

    DB::table('app_users')->where('user_id', $userId)->delete();

    expect(DB::table('user_food_preferences')->where('user_id', $userId)->count())->toBe(0);
});
