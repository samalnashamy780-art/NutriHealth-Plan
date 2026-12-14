<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('creates one nutrition profile per account with schema defaults and cascade deletion', function () {
    expect(Schema::hasTable('nutrition_profiles'))->toBeTrue();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Profile Owner',
        'email' => 'profile-owner@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');

    DB::table('nutrition_profiles')->insert([
        'user_id' => $userId,
    ]);

    $profile = DB::table('nutrition_profiles')->where('user_id', $userId)->first();

    expect($profile->sex)->toBe('unspecified')
        ->and($profile->activity_level)->toBe('moderate')
        ->and($profile->physiological_state)->toBe('none')
        ->and($profile->nutrition_goal)->toBe('balanced');

    DB::table('app_users')->where('user_id', $userId)->delete();

    expect(DB::table('nutrition_profiles')->where('user_id', $userId)->exists())->toBeFalse();
});

it('rejects invalid physiological state combinations and meal counts', function () {
    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Profile Owner',
        'email' => 'profile-rules@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');

    expect(fn () => DB::table('nutrition_profiles')->insert([
        'user_id' => $userId,
        'sex' => 'male',
        'physiological_state' => 'pregnancy',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrition_profiles')->insert([
        'user_id' => $userId,
        'preferred_meals_per_day' => 9,
    ]))->toThrow(QueryException::class);
});

it('creates health conditions with valid categories and unique reference codes', function () {
    expect(Schema::hasTable('health_conditions'))->toBeTrue();

    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'COND-1',
        'name_ar' => 'Condition',
    ], 'health_condition_id');

    expect(DB::table('health_conditions')
        ->where('health_condition_id', $conditionId)
        ->value('condition_category'))->toBe('other');

    expect(fn () => DB::table('health_conditions')->insert([
        'condition_code' => 'COND-1',
        'name_ar' => 'Duplicate code',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('health_conditions')->insert([
        'name_ar' => 'Invalid category',
        'condition_category' => 'infectious',
    ]))->toThrow(QueryException::class);
});

it('enforces user condition category, allergy, and uniqueness rules', function () {
    expect(Schema::hasTable('user_health_conditions'))->toBeTrue();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Condition Owner',
        'email' => 'condition-owner@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');
    $conditionId = DB::table('health_conditions')->insertGetId([
        'name_ar' => 'Condition',
        'condition_category' => 'metabolic',
    ], 'health_condition_id');
    $allergyConditionId = DB::table('health_conditions')->insertGetId([
        'name_ar' => 'Allergy',
        'condition_category' => 'allergy',
    ], 'health_condition_id');
    $allergenId = DB::table('allergens')->insertGetId([
        'name_ar' => 'Peanut',
    ], 'allergen_id');

    DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $conditionId,
        'condition_category' => 'metabolic',
    ]);

    expect(fn () => DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $conditionId,
        'condition_category' => 'metabolic',
    ]))->toThrow(QueryException::class);

    DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $allergyConditionId,
        'condition_category' => 'allergy',
        'allergen_id' => $allergenId,
    ]);

    expect(fn () => DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $allergyConditionId,
        'condition_category' => 'allergy',
        'allergen_id' => $allergenId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $conditionId,
        'condition_category' => 'allergy',
        'allergen_id' => $allergenId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $allergyConditionId,
        'condition_category' => 'allergy',
    ]))->toThrow(QueryException::class);
});

it('enforces user condition status and date consistency', function () {
    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Condition Owner',
        'email' => 'condition-status@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');
    $conditionId = DB::table('health_conditions')->insertGetId([
        'name_ar' => 'Condition',
    ], 'health_condition_id');

    $condition = [
        'user_id' => $userId,
        'health_condition_id' => $conditionId,
        'condition_category' => 'other',
    ];

    expect(fn () => DB::table('user_health_conditions')->insert($condition + [
        'condition_status' => 'resolved',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('user_health_conditions')->insert($condition + [
        'condition_status' => 'suspected',
        'diagnosed_on' => '2025-01-02',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('user_health_conditions')->insert($condition + [
        'diagnosed_on' => '2025-01-03',
        'resolved_on' => '2025-01-02',
    ]))->toThrow(QueryException::class);

    DB::table('user_health_conditions')->insert($condition + [
        'condition_status' => 'resolved',
        'diagnosed_on' => '2025-01-01',
        'resolved_on' => '2025-01-02',
    ]);
});

it('allows uncoded allergens and enforces unique allergen codes', function () {
    expect(Schema::hasTable('allergens'))->toBeTrue();

    DB::table('allergens')->insert([
        'name_ar' => 'Allergen one',
    ]);
    DB::table('allergens')->insert([
        'name_ar' => 'Allergen two',
    ]);

    DB::table('allergens')->insert([
        'allergen_code' => 'ALL-1',
        'name_ar' => 'Allergen with code',
    ]);

    expect(fn () => DB::table('allergens')->insert([
        'allergen_code' => 'ALL-1',
        'name_ar' => 'Duplicate allergen',
    ]))->toThrow(QueryException::class);
});
