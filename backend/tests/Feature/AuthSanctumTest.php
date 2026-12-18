<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

it('authenticates an active account and returns its personal access token', function () {
    $user = User::factory()->create([
        'full_name' => 'Staff User',
        'email' => 'staff@example.test',
        'password_hash' => 'password',
        'account_role' => 'administrator',
        'account_status' => 'active',
    ]);

    $response = $this->postJson('/api/v1/auth/login', [
        'email' => 'staff@example.test',
        'password' => 'password',
    ]);

    $response->assertOk()
        ->assertJsonPath('data.account.user_id', $user->user_id)
        ->assertJsonPath('data.account.email', 'staff@example.test')
        ->assertJsonStructure(['data' => ['token', 'account']]);
});

it('rejects invalid credentials and inactive accounts', function () {
    User::factory()->create([
        'email' => 'active@example.test',
        'password_hash' => 'password',
        'account_status' => 'active',
    ]);

    $this->postJson('/api/v1/auth/login', [
        'email' => 'active@example.test',
        'password' => 'wrong-password',
    ])->assertUnprocessable();

    User::factory()->create([
        'email' => 'suspended@example.test',
        'password_hash' => 'password',
        'account_status' => 'suspended',
    ]);

    $this->postJson('/api/v1/auth/login', [
        'email' => 'suspended@example.test',
        'password' => 'password',
    ])->assertUnprocessable();
});

it('returns the account and revokes the current token', function () {
    $user = User::factory()->create([
        'email' => 'token@example.test',
        'password_hash' => 'password',
        'account_status' => 'active',
    ]);

    $login = $this->postJson('/api/v1/auth/login', [
        'email' => 'token@example.test',
        'password' => 'password',
    ]);

    $token = $login->json('data.token');

    $this->withToken($token)
        ->getJson('/api/v1/auth/account')
        ->assertOk()
        ->assertJsonPath('data.user_id', $user->user_id);

    $this->withToken($token)
        ->postJson('/api/v1/auth/logout')
        ->assertNoContent();

    [$tokenId, $secret] = explode('|', $token, 2);
    $this->assertDatabaseMissing('personal_access_tokens', [
        'id' => (int) $tokenId,
        'token' => hash('sha256', $secret),
    ]);

    auth()->forgetGuards();
    $this->getJson('/api/v1/auth/account', [
        'Authorization' => 'Bearer '.$token,
    ])
        ->assertUnauthorized();
});

it('rejects protected account routes without authentication', function () {
    $this->getJson('/api/v1/auth/account')->assertUnauthorized();
    $this->postJson('/api/v1/auth/logout')->assertUnauthorized();
});
