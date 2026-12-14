<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('enforces indicator codes, measurement units, and value kinds', function () {
    expect(Schema::hasTable('health_indicators'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'kg',
        'name_ar' => 'كيلوجرام',
        'symbol' => 'kg',
        'dimension' => 'mass',
        'base_unit_code' => 'kg',
    ], 'unit_id');

    $indicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'WEIGHT',
        'name_ar' => 'الوزن',
        'indicator_type' => 'anthropometric',
        'default_unit_id' => $unitId,
    ], 'health_indicator_id');

    expect(DB::table('health_indicators')
        ->where('health_indicator_id', $indicatorId)
        ->value('value_kind'))->toBe('numeric');

    DB::table('health_indicators')->insert([
        'indicator_code' => 'STATUS_NOTE',
        'name_ar' => 'ملاحظة الحالة',
        'indicator_type' => 'other',
        'value_kind' => 'text',
    ]);

    expect(fn () => DB::table('health_indicators')->insert([
        'indicator_code' => 'lowercase',
        'name_ar' => 'Invalid code',
        'indicator_type' => 'other',
        'default_unit_id' => $unitId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('health_indicators')->insert([
        'indicator_code' => 'MISSING_UNIT',
        'name_ar' => 'Missing unit',
        'indicator_type' => 'other',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('health_indicators')->insert([
        'indicator_code' => 'TEXT_WITH_UNIT',
        'name_ar' => 'Text with unit',
        'indicator_type' => 'other',
        'value_kind' => 'text',
        'default_unit_id' => $unitId,
    ]))->toThrow(QueryException::class);
});

it('enforces observation value shape, indicator kind, and account cascade', function () {
    expect(Schema::hasTable('health_observations'))->toBeTrue();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Observation Owner',
        'email' => 'observation-owner@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');
    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'bpm',
        'name_ar' => 'نبضة في الدقيقة',
        'symbol' => 'bpm',
        'dimension' => 'rate',
        'base_unit_code' => 'bpm',
    ], 'unit_id');
    $numericIndicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'HEART_RATE',
        'name_ar' => 'معدل ضربات القلب',
        'indicator_type' => 'vital_sign',
        'default_unit_id' => $unitId,
    ], 'health_indicator_id');
    $textIndicatorId = DB::table('health_indicators')->insertGetId([
        'indicator_code' => 'SYMPTOM_NOTE',
        'name_ar' => 'ملاحظة الأعراض',
        'indicator_type' => 'other',
        'value_kind' => 'text',
    ], 'health_indicator_id');

    $numericObservationId = DB::table('health_observations')->insertGetId([
        'user_id' => $userId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'value_numeric' => '72.25',
        'unit_id' => $unitId,
        'measured_at' => '2026-12-12 10:00:00',
    ], 'observation_id');
    $textObservationId = DB::table('health_observations')->insertGetId([
        'user_id' => $userId,
        'health_indicator_id' => $textIndicatorId,
        'value_kind' => 'text',
        'value_text' => 'No symptoms reported',
        'measured_at' => '2026-12-12 10:05:00',
        'observation_source' => 'practitioner',
    ], 'observation_id');

    expect(DB::table('health_observations')
        ->where('observation_id', $numericObservationId)
        ->value('value_numeric'))->toBe('72.250000')
        ->and(DB::table('health_observations')
            ->where('observation_id', $textObservationId)
            ->value('observation_source'))->toBe('practitioner');

    expect(fn () => DB::table('health_observations')->insert([
        'user_id' => $userId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'value_numeric' => '72.25',
        'measured_at' => '2026-12-12 10:10:00',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('health_observations')->insert([
        'user_id' => $userId,
        'health_indicator_id' => $textIndicatorId,
        'value_kind' => 'text',
        'value_text' => 'Invalid unit shape',
        'unit_id' => $unitId,
        'measured_at' => '2026-12-12 10:15:00',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('health_observations')->insert([
        'user_id' => $userId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'text',
        'value_text' => 'Wrong indicator kind',
        'measured_at' => '2026-12-12 10:20:00',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('health_observations')->insert([
        'user_id' => $userId,
        'health_indicator_id' => $numericIndicatorId,
        'value_kind' => 'numeric',
        'value_numeric' => '72.25',
        'unit_id' => $unitId,
        'measured_at' => '2026-12-12 10:25:00',
        'observation_source' => 'unknown',
    ]))->toThrow(QueryException::class);

    DB::table('app_users')->where('user_id', $userId)->delete();

    expect(DB::table('health_observations')
        ->where('user_id', $userId)
        ->exists())->toBeFalse();
});
