<?php

declare(strict_types=1);

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DataReleaseBatchImportApiTest extends TestCase
{
    use RefreshDatabase;

    private function createDraftRelease(): int
    {
        $sourceId = DB::table('data_sources')->insertGetId([
            'source_code' => 'IMP-SRC',
            'source_name' => 'Import Source',
            'publisher_type' => 'academic',
            'source_type' => 'food_database',
        ], 'data_source_id');

        return DB::table('data_releases')->insertGetId([
            'data_source_id' => $sourceId,
            'version_label' => '2027.1-draft',
            'release_status' => 'draft',
        ], 'data_release_id');
    }

    public function test_imports_valid_batch_atomically(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);
        $releaseId = $this->createDraftRelease();

        $this->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/import", [
            'food_items' => [
                ['food_code' => 'IMP-01', 'name_ar' => 'عدس أحمر', 'name_en' => 'Red lentil'],
                ['food_code' => 'IMP-02', 'name_ar' => 'حمص', 'name_en' => 'Chickpea'],
            ],
        ])
            ->assertCreated()
            ->assertJsonPath('data.imported_count', 2);

        $this->assertDatabaseCount('food_items', 2);
    }

    public function test_rolls_back_all_rows_when_validation_fails(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);
        $releaseId = $this->createDraftRelease();

        $this->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/import", [
            'food_items' => [
                ['food_code' => 'IMP-01', 'name_ar' => 'عدس أحمر'],
                ['food_code' => 'IMP-01', 'name_ar' => ''],
            ],
        ])
            ->assertStatus(422)
            ->assertJsonStructure(['blocking_errors', 'warnings']);

        $this->assertDatabaseCount('food_items', 0);
    }

    public function test_rejects_import_on_non_draft_release(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);
        $releaseId = $this->createDraftRelease();
        DB::table('data_releases')
            ->where('data_release_id', $releaseId)
            ->update(['release_status' => 'published', 'published_at' => now()]);

        $this->postJson("/api/v1/staff/governance/data-releases/{$releaseId}/import", [
            'food_items' => [
                ['food_code' => 'IMP-01', 'name_ar' => 'عدس أحمر'],
            ],
        ])->assertStatus(409);
    }
}
