<?php

declare(strict_types=1);

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DataReleaseCompareApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_compares_two_releases_from_same_source(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $sourceId = DB::table('data_sources')->insertGetId([
            'source_code' => 'CMP-SRC',
            'source_name' => 'Compare Source',
            'publisher_type' => 'academic',
            'source_type' => 'food_database',
        ], 'data_source_id');

        $baseId = DB::table('data_releases')->insertGetId([
            'data_source_id' => $sourceId,
            'version_label' => '2026.1',
            'release_status' => 'published',
            'published_at' => now(),
        ], 'data_release_id');

        $targetId = DB::table('data_releases')->insertGetId([
            'data_source_id' => $sourceId,
            'version_label' => '2027.1',
            'release_status' => 'draft',
        ], 'data_release_id');

        DB::table('food_items')->insert([
            [
                'food_code' => 'F001-2026',
                'name_ar' => 'عدس أحمر',
                'name_en' => 'Red lentil',
                'data_release_id' => $baseId,
                'is_active' => true,
            ],
            [
                'food_code' => 'F002-2026',
                'name_ar' => 'بصل',
                'name_en' => 'Onion',
                'data_release_id' => $baseId,
                'is_active' => true,
            ],
            [
                'food_code' => 'F001-2027',
                'name_ar' => 'عدس أحمر مقشر',
                'name_en' => 'Red lentil',
                'data_release_id' => $targetId,
                'is_active' => true,
            ],
            [
                'food_code' => 'F003-2027',
                'name_ar' => 'ثوم',
                'name_en' => 'Garlic',
                'data_release_id' => $targetId,
                'is_active' => true,
            ],
        ]);

        $this->getJson("/api/v1/staff/governance/data-releases/compare?base_release_id={$baseId}&target_release_id={$targetId}")
            ->assertOk()
            ->assertJsonPath('data.summary.added', 1)
            ->assertJsonPath('data.summary.modified', 1)
            ->assertJsonPath('data.summary.removed', 1)
            ->assertJsonPath('data.food_items.added.0', 'Garlic')
            ->assertJsonPath('data.food_items.removed.0', 'Onion')
            ->assertJsonPath('data.food_items.modified.0.key', 'Red lentil');
    }

    public function test_rejects_comparing_releases_from_different_sources(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $src1 = DB::table('data_sources')->insertGetId([
            'source_code' => 'SRC-1',
            'source_name' => 'Source 1',
            'publisher_type' => 'academic',
            'source_type' => 'food_database',
        ], 'data_source_id');
        $src2 = DB::table('data_sources')->insertGetId([
            'source_code' => 'SRC-2',
            'source_name' => 'Source 2',
            'publisher_type' => 'academic',
            'source_type' => 'food_database',
        ], 'data_source_id');

        $r1 = DB::table('data_releases')->insertGetId([
            'data_source_id' => $src1,
            'version_label' => '1.0',
            'release_status' => 'draft',
        ], 'data_release_id');
        $r2 = DB::table('data_releases')->insertGetId([
            'data_source_id' => $src2,
            'version_label' => '1.0',
            'release_status' => 'draft',
        ], 'data_release_id');

        $this->getJson("/api/v1/staff/governance/data-releases/compare?base_release_id={$r1}&target_release_id={$r2}")
            ->assertStatus(422);
    }
}
