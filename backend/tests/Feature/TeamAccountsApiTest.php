<?php

declare(strict_types=1);

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TeamAccountsApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_non_admin_cannot_manage_team_accounts(): void
    {
        $editor = User::factory()->create(['account_role' => 'data_editor']);
        Sanctum::actingAs($editor);

        $this->getJson('/api/v1/staff/team/accounts')->assertForbidden();
    }

    public function test_admin_can_list_create_and_suspend_without_deleting(): void
    {
        $admin = User::factory()->create(['account_role' => 'administrator']);
        Sanctum::actingAs($admin);

        $created = $this->postJson('/api/v1/staff/team/accounts', [
            'full_name' => 'سلمى',
            'email' => 'salma.staff@example.com',
            'account_role' => 'data_editor',
            'password' => 'Pass12345',
        ])
            ->assertCreated()
            ->assertJsonPath('data.account_role', 'data_editor')
            ->assertJsonPath('data.account_status', 'active');

        $staffId = $created->json('data.user_id');

        $staffUser = User::query()->findOrFail($staffId);
        $staffUser->createToken('test-session');
        $this->assertCount(1, $staffUser->tokens);

        $this->patchJson("/api/v1/staff/team/accounts/{$staffId}/status", [
            'account_status' => 'suspended',
        ])
            ->assertOk()
            ->assertJsonPath('data.account_status', 'suspended');

        $this->assertDatabaseHas('app_users', [
            'user_id' => $staffId,
            'account_status' => 'suspended',
        ]);
        $this->assertCount(0, $staffUser->fresh()->tokens);

        $this->patchJson("/api/v1/staff/team/accounts/{$admin->user_id}/status", [
            'account_status' => 'suspended',
        ])->assertStatus(409);

        $this->getJson('/api/v1/staff/team/accounts')
            ->assertOk()
            ->assertJsonCount(2, 'data');
    }

    public function test_authenticated_user_can_change_password_and_tokens_are_revoked(): void
    {
        $user = User::factory()->create([
            'account_role' => 'data_editor',
            'password_hash' => 'OldPass123',
        ]);
        $user->createToken('session-1');
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/auth/password', [
            'current_password' => 'OldPass123',
            'new_password' => 'NewPass456',
            'new_password_confirmation' => 'NewPass456',
        ])
            ->assertOk()
            ->assertJsonPath('data.password_changed', true);

        $fresh = $user->fresh();
        $this->assertTrue(Hash::check('NewPass456', $fresh->password_hash));
        $this->assertCount(0, $fresh->tokens);
    }
}
