<?php

declare(strict_types=1);

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CriteriaTestBenchApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_unauthenticated_request_is_rejected(): void
    {
        $this->postJson('/api/v1/staff/criteria/evaluate-profile', [
            'age_months' => 300,
        ])->assertUnauthorized();
    }

    public function test_member_cannot_access_criteria_test_bench(): void
    {
        $member = User::factory()->create(['account_role' => 'member']);
        Sanctum::actingAs($member);

        $this->postJson('/api/v1/staff/criteria/evaluate-profile', [
            'age_months' => 300,
        ])->assertForbidden();
    }

    public function test_staff_can_evaluate_virtual_profile(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $this->postJson('/api/v1/staff/criteria/evaluate-profile', [
            'age_months' => null,
            'sex' => 'female',
            'physiological_state' => 'pregnancy',
        ])
            ->assertOk()
            ->assertJsonStructure([
                'data' => [
                    'algorithm_version',
                    'summary' => ['applicable', 'not_applicable', 'unknown'],
                    'results',
                ],
            ])
            ->assertJsonPath('data.algorithm_version', 'criteria-evaluation-v1');
    }
}
