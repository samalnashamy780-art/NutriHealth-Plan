<?php

declare(strict_types=1);

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class DashboardApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_request_is_rejected(): void
    {
        $this->getJson('/api/v1/staff/administration/dashboard')
            ->assertUnauthorized();
    }

    public function test_member_cannot_read_staff_dashboard(): void
    {
        $member = User::factory()->create(['account_role' => 'member']);
        Sanctum::actingAs($member);

        $this->getJson('/api/v1/staff/administration/dashboard')
            ->assertForbidden();
    }

    public function test_staff_can_read_dashboard_counts_and_quality_metrics(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $response = $this->getJson('/api/v1/staff/administration/dashboard')
            ->assertOk()
            ->assertJsonStructure([
                'data' => [
                    'counts' => [
                        'food_items',
                        'active_food_items',
                        'recipes',
                        'criteria',
                        'data_releases',
                        'pending_reviews',
                        'users',
                    ],
                    'quality' => [
                        'food_items_with_nutrients',
                        'food_items_with_portions',
                        'food_items_with_allergens',
                        'food_items_missing_nutrients',
                        'food_items_missing_allergens',
                        'recipes_pending_review',
                    ],
                ],
            ]);

        $this->assertSame(1, $response->json('data.counts.users'));
        $this->assertSame(0, $response->json('data.counts.food_items'));
        $this->assertSame(0, $response->json('data.counts.pending_reviews'));
    }
}
