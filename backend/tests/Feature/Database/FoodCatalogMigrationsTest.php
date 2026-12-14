<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('creates hierarchical food groups with unique codes', function () {
    expect(Schema::hasTable('food_groups'))->toBeTrue();

    $parentId = DB::table('food_groups')->insertGetId([
        'group_code' => 'PLANTS',
        'name_ar' => 'نباتات',
    ], 'food_group_id');
    $childId = DB::table('food_groups')->insertGetId([
        'parent_group_id' => $parentId,
        'group_code' => 'FRUITS',
        'name_ar' => 'فواكه',
    ], 'food_group_id');

    expect(DB::table('food_groups')
        ->where('food_group_id', $childId)
        ->value('parent_group_id'))->toBe($parentId);

    expect(fn () => DB::table('food_groups')->insert([
        'group_code' => 'PLANTS',
        'name_ar' => 'Duplicate group',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_groups')->insert([
        'parent_group_id' => $parentId + 1000,
        'group_code' => 'MISSING_PARENT',
        'name_ar' => 'Missing parent',
    ]))->toThrow(QueryException::class);
});

it('links foods to groups and releases and allows missing food codes', function () {
    expect(Schema::hasTable('food_items'))->toBeTrue();

    $groupId = DB::table('food_groups')->insertGetId([
        'group_code' => 'GRAINS',
        'name_ar' => 'حبوب',
    ], 'food_group_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food catalog source',
        'source_code' => 'FOOD-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');

    DB::table('food_items')->insert([
        'name_ar' => 'عنصر بلا رمز 1',
        'data_release_id' => $releaseId,
    ]);
    DB::table('food_items')->insert([
        'name_ar' => 'عنصر بلا رمز 2',
        'data_release_id' => $releaseId,
    ]);

    $foodId = DB::table('food_items')->insertGetId([
        'food_code' => 'FOOD-1',
        'name_ar' => 'قمح',
        'food_group_id' => $groupId,
        'data_release_id' => $releaseId,
    ], 'food_item_id');

    expect(DB::table('food_items')
        ->where('food_item_id', $foodId)
        ->value('food_group_id'))->toBe($groupId);

    expect(fn () => DB::table('food_items')->insert([
        'food_code' => 'FOOD-1',
        'name_ar' => 'Duplicate food',
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_items')->insert([
        'name_ar' => 'Missing release',
        'data_release_id' => $releaseId + 1000,
    ]))->toThrow(QueryException::class);
});

it('enforces nutrient codes, groups, and measurement-unit relationships', function () {
    expect(Schema::hasTable('nutrients'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'mg',
        'name_ar' => 'ملليجرام',
        'symbol' => 'mg',
        'dimension' => 'mass',
        'base_unit_code' => 'mg',
    ], 'unit_id');

    $nutrientId = DB::table('nutrients')->insertGetId([
        'nutrient_code' => 'PROTEIN_G',
        'name_ar' => 'بروتين',
        'nutrient_group' => 'protein',
        'unit_id' => $unitId,
    ], 'nutrient_id');

    expect(DB::table('nutrients')
        ->where('nutrient_id', $nutrientId)
        ->value('nutrient_group'))->toBe('protein');

    expect(fn () => DB::table('nutrients')->insert([
        'nutrient_code' => 'lowercase',
        'name_ar' => 'رمز غير صالح',
        'nutrient_group' => 'protein',
        'unit_id' => $unitId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrients')->insert([
        'nutrient_code' => 'INVALID_GROUP',
        'name_ar' => 'مجموعة غير صالحة',
        'nutrient_group' => 'macronutrient',
        'unit_id' => $unitId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('nutrients')->insert([
        'nutrient_code' => 'MISSING_UNIT',
        'name_ar' => 'وحدة مفقودة',
        'nutrient_group' => 'vitamin',
    ]))->toThrow(QueryException::class);
});

it('enforces food nutrient value states, nonnegative amounts, positive basis, and release lineage', function () {
    expect(Schema::hasTable('food_nutrient_values'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'base_unit_code' => 'g',
    ], 'unit_id');
    $nutrientId = DB::table('nutrients')->insertGetId([
        'nutrient_code' => 'FIBER_G',
        'name_ar' => 'ألياف',
        'nutrient_group' => 'fiber',
        'unit_id' => $unitId,
    ], 'nutrient_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food nutrient source',
        'source_code' => 'FOOD-NUTRIENT-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'تفاح',
        'data_release_id' => $releaseId,
    ], 'food_item_id');

    DB::table('food_nutrient_values')->insert([
        'food_item_id' => $foodId,
        'nutrient_id' => $nutrientId,
        'food_state' => 'raw',
        'nutrient_amount' => 2.4,
        'basis_g' => 100,
        'data_release_id' => $releaseId,
    ]);

    expect(fn () => DB::table('food_nutrient_values')->insert([
        'food_item_id' => $foodId,
        'nutrient_id' => $nutrientId,
        'food_state' => 'raw',
        'nutrient_amount' => 3.1,
        'basis_g' => 100,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_nutrient_values')->insert([
        'food_item_id' => $foodId,
        'nutrient_id' => $nutrientId,
        'food_state' => 'boiled',
        'nutrient_amount' => 2.4,
        'basis_g' => 100,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_nutrient_values')->insert([
        'food_item_id' => $foodId,
        'nutrient_id' => $nutrientId,
        'nutrient_amount' => -0.1,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_nutrient_values')->insert([
        'food_item_id' => $foodId,
        'nutrient_id' => $nutrientId,
        'nutrient_amount' => 0,
        'basis_g' => 0,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_nutrient_values')->insert([
        'food_item_id' => $foodId,
        'nutrient_id' => $nutrientId,
        'nutrient_amount' => 1,
        'data_release_id' => $releaseId + 1000,
    ]))->toThrow(QueryException::class);

    DB::table('food_items')->where('food_item_id', $foodId)->delete();

    expect(DB::table('food_nutrient_values')
        ->where('food_item_id', $foodId)
        ->count())->toBe(0);
});

it('enforces portion conversions and permits only one default portion per food release', function () {
    expect(Schema::hasTable('food_portions'))->toBeTrue();

    $unitId = DB::table('measurement_units')->insertGetId([
        'unit_code' => 'cup',
        'name_ar' => 'كوب',
        'symbol' => 'cup',
        'dimension' => 'volume',
        'base_unit_code' => 'cup',
    ], 'unit_id');
    $sourceId = DB::table('data_sources')->insertGetId([
        'source_name' => 'Food portion source',
        'source_code' => 'FOOD-PORTION-SOURCE',
    ], 'data_source_id');
    $releaseId = DB::table('data_releases')->insertGetId([
        'data_source_id' => $sourceId,
        'version_label' => '2026.1',
    ], 'data_release_id');
    $foodId = DB::table('food_items')->insertGetId([
        'name_ar' => 'أرز',
        'data_release_id' => $releaseId,
    ], 'food_item_id');

    $defaultPortionId = DB::table('food_portions')->insertGetId([
        'food_item_id' => $foodId,
        'unit_id' => $unitId,
        'portion_label_ar' => 'كوب',
        'portion_quantity' => 1,
        'grams_equivalent' => 180,
        'data_release_id' => $releaseId,
        'is_default' => true,
    ], 'food_portion_id');

    DB::table('food_portions')->insert([
        'food_item_id' => $foodId,
        'unit_id' => $unitId,
        'portion_label_ar' => 'نصف كوب',
        'portion_quantity' => 0.5,
        'grams_equivalent' => 90,
        'data_release_id' => $releaseId,
    ]);
    DB::table('food_portions')->insert([
        'food_item_id' => $foodId,
        'unit_id' => $unitId,
        'portion_label_ar' => 'ملعقتان',
        'portion_quantity' => 0.25,
        'grams_equivalent' => 45,
        'data_release_id' => $releaseId,
    ]);

    expect(DB::table('food_portions')
        ->where('food_portion_id', $defaultPortionId)
        ->value('default_key'))->toBe(1);
    expect(DB::table('food_portions')
        ->where('is_default', false)
        ->where('food_item_id', $foodId)
        ->count())->toBe(2);
    expect(DB::table('food_portions')
        ->where('food_item_id', $foodId)
        ->whereNull('default_key')
        ->count())->toBe(2);

    expect(fn () => DB::table('food_portions')->insert([
        'food_item_id' => $foodId,
        'unit_id' => $unitId,
        'portion_label_ar' => 'كوب افتراضي آخر',
        'portion_quantity' => 2,
        'grams_equivalent' => 360,
        'data_release_id' => $releaseId,
        'is_default' => true,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_portions')->insert([
        'food_item_id' => $foodId,
        'unit_id' => $unitId,
        'portion_label_ar' => 'كمية صفرية',
        'portion_quantity' => 0,
        'grams_equivalent' => 1,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_portions')->insert([
        'food_item_id' => $foodId,
        'unit_id' => $unitId,
        'portion_label_ar' => 'تحويل صفري',
        'grams_equivalent' => 0,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('food_portions')->insert([
        'food_item_id' => $foodId,
        'unit_id' => $unitId + 1000,
        'portion_label_ar' => 'وحدة مفقودة',
        'grams_equivalent' => 1,
        'data_release_id' => $releaseId,
    ]))->toThrow(QueryException::class);

    DB::table('food_items')->where('food_item_id', $foodId)->delete();

    expect(DB::table('food_portions')
        ->where('food_item_id', $foodId)
        ->count())->toBe(0);
});
