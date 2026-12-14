<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('creates base units and constrains conversions to their dimension', function () {
    expect(Schema::hasTable('measurement_units'))->toBeTrue();

    DB::table('measurement_units')->insert([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'g',
    ]);

    DB::table('measurement_units')->insert([
        'unit_code' => 'kg',
        'name_ar' => 'كيلوجرام',
        'symbol' => 'kg',
        'dimension' => 'mass',
        'factor_to_base' => 1000,
        'base_unit_code' => 'g',
    ]);

    expect(DB::table('measurement_units')->where('unit_code', 'kg')->value('factor_to_base'))
        ->toBe('1000.00000000');
});

it('rejects invalid unit dimensions, factors, and base-unit dimensions', function () {
    DB::table('measurement_units')->insert([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'g',
    ]);

    expect(fn () => DB::table('measurement_units')->insert([
        'unit_code' => 'invalid',
        'name_ar' => 'Invalid',
        'symbol' => 'x',
        'dimension' => 'mass',
        'factor_to_base' => 0,
        'base_unit_code' => 'g',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('measurement_units')->insert([
        'unit_code' => 'cup',
        'name_ar' => 'Cup',
        'symbol' => 'cup',
        'dimension' => 'volume',
        'base_unit_code' => 'g',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('measurement_units')->insert([
        'unit_code' => 'invalid-dimension',
        'name_ar' => 'Invalid',
        'symbol' => 'x',
        'dimension' => 'distance',
        'base_unit_code' => 'invalid-dimension',
    ]))->toThrow(QueryException::class);
});

it('creates data sources with nullable unique codes and valid classifications', function () {
    expect(Schema::hasTable('data_sources'))->toBeTrue();

    DB::table('data_sources')->insert([
        'source_name' => 'Source without a code',
    ]);
    DB::table('data_sources')->insert([
        'source_name' => 'Another source without a code',
    ]);

    DB::table('data_sources')->insert([
        'source_code' => 'SRC-1',
        'source_name' => 'First source',
        'publication_year' => 2020,
    ]);

    expect(fn () => DB::table('data_sources')->insert([
        'source_code' => 'SRC-1',
        'source_name' => 'Duplicate source',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_sources')->insert([
        'source_code' => 'SRC-2',
        'source_name' => 'Invalid publisher',
        'publisher_type' => 'unknown',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_sources')->insert([
        'source_name' => 'Invalid publication year',
        'publication_year' => 1800,
    ]))->toThrow(QueryException::class);
});

it('enforces data release source, version, status, and publication constraints', function () {
    $dataSourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Reference source',
        'source_code' => 'REF-1',
    ], 'data_source_id');

    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $dataSourceId,
        'version_label' => '2026',
    ], 'data_release_id');

    expect(DB::table('data_releases')->where('data_release_id', $releaseId)->value('release_status'))
        ->toBe('draft');

    expect(fn () => DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId,
        'version_label' => 'invalid-published',
        'release_status' => 'published',
    ]))->toThrow(QueryException::class);

    DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId,
        'version_label' => 'published',
        'release_status' => 'published',
        'published_at' => now(),
    ]);

    expect(fn () => DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId,
        'version_label' => 'invalid-in-review',
        'release_status' => 'in_review',
        'published_at' => now(),
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId,
        'version_label' => 'invalid-status',
        'release_status' => 'withdrawn',
    ]))->toThrow(QueryException::class);

    DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId,
        'version_label' => 'duplicate',
    ]);

    expect(fn () => DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId,
        'version_label' => 'duplicate',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('data_releases')->insert([
        'data_source_id' => $dataSourceId + 1000,
        'version_label' => 'missing-source',
    ]))->toThrow(QueryException::class);
});
