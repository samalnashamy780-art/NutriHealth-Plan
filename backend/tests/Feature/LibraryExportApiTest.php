<?php

declare(strict_types=1);

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LibraryExportApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_request_is_rejected(): void
    {
        $this->getJson('/api/v1/staff/administration/library-export')
            ->assertUnauthorized();
    }

    public function test_member_cannot_export_library(): void
    {
        $member = User::factory()->create(['account_role' => 'member']);
        Sanctum::actingAs($member);

        $this->getJson('/api/v1/staff/administration/library-export')
            ->assertForbidden();
    }

    public function test_staff_can_export_full_library_json(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $this->getJson('/api/v1/staff/administration/library-export')
            ->assertOk()
            ->assertJsonStructure([
                'data' => [
                    'exported_at',
                    'sections',
                    'library' => [
                        'data_sources',
                        'data_releases',
                        'measurement_units',
                        'nutrients',
                        'food_groups',
                        'allergens',
                        'health_conditions',
                        'health_indicators',
                        'food_items',
                        'dishes',
                        'recipes',
                        'nutrient_criteria',
                        'indicator_criteria',
                    ],
                ],
            ]);
    }

    public function test_rejects_unknown_section(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $this->getJson('/api/v1/staff/administration/library-export?section=unknown_table')
            ->assertStatus(422);
    }
}
