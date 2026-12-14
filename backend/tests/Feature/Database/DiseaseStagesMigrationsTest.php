<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('validates disease stage codes and links user conditions only to matching stages', function () {
    expect(Schema::hasTable('disease_stages'))->toBeTrue();

    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Disease stage source',
        'source_code' => 'DISEASE-STAGE-SOURCE',
    ], 'data_source_id');
    $conditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'CHRONIC_KIDNEY',
        'name_ar' => 'مرض كلوي مزمن',
        'condition_category' => 'renal',
    ], 'health_condition_id');
    $otherConditionId = DB::table('health_conditions')->insertGetId([
        'condition_code' => 'KIDNEY_OTHER',
        'name_ar' => 'حالة كلوية أخرى',
        'condition_category' => 'renal',
    ], 'health_condition_id');
    $stageId = DB::table('disease_stages')->insertGetId([
        'health_condition_id' => $conditionId,
        'classification_system' => 'ckd',
        'stage_code' => 'G3a',
        'name_ar' => 'المرحلة الثالثة أ',
        'data_source_id' => $sourceId,
    ], 'disease_stage_id');

    expect(fn () => DB::table('disease_stages')->insert([
        'health_condition_id' => $conditionId,
        'classification_system' => 'ckd',
        'stage_code' => 'G3a',
        'name_ar' => 'مرحلة مكررة',
        'data_source_id' => $sourceId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('disease_stages')->insert([
        'health_condition_id' => $conditionId,
        'classification_system' => 'CKD',
        'stage_code' => 'G3b',
        'name_ar' => 'رمز نظام غير صالح',
        'data_source_id' => $sourceId,
    ]))->toThrow(QueryException::class);

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Stage User',
        'email' => 'stage-user@example.test',
        'password_hash' => 'test-hash',
    ], 'user_id');

    DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $conditionId,
        'condition_category' => 'renal',
        'disease_stage_id' => $stageId,
    ]);

    expect(fn () => DB::table('user_health_conditions')->insert([
        'user_id' => $userId,
        'health_condition_id' => $otherConditionId,
        'condition_category' => 'renal',
        'disease_stage_id' => $stageId,
    ]))->toThrow(QueryException::class);
});
