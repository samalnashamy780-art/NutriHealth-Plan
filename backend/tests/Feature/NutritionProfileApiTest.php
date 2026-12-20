<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;

uses(DatabaseTransactions::class);

function nutritionProfileToken(): array
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'member',
    ]);

    return [$user, $user->createToken('test')->plainTextToken];
}

it('shows null until the member creates a nutrition profile', function () {
    [$user, $token] = nutritionProfileToken();

    auth()->forgetGuards();
    $this->withToken($token)
        ->getJson('/api/v1/member/profile/nutrition')
        ->assertOk()
        ->assertExactJson(['data' => null]);
});

it('creates and updates a member nutrition profile', function () {
    [, $token] = nutritionProfileToken();

    auth()->forgetGuards();
    $this->withToken($token)
        ->putJson('/api/v1/member/profile/nutrition', [
            'date_of_birth' => '1995-05-10',
            'sex' => 'female',
            'activity_level' => 'active',
            'physiological_state' => 'pregnancy',
            'nutrition_goal' => 'maintain',
            'dietary_pattern' => 'vegetarian',
            'preferred_meals_per_day' => 5,
            'profile_notes' => 'Test profile.',
        ])
        ->assertCreated()
        ->assertJsonPath('data.sex', 'female')
        ->assertJsonPath('data.physiological_state', 'pregnancy')
        ->assertJsonPath('data.preferred_meals_per_day', 5);

    auth()->forgetGuards();
    $this->withToken($token)
        ->putJson('/api/v1/member/profile/nutrition', [
            'physiological_state' => 'none',
            'activity_level' => 'moderate',
        ])
        ->assertOk()
        ->assertJsonPath('data.physiological_state', 'none')
        ->assertJsonPath('data.activity_level', 'moderate');
});

it('rejects pregnancy or lactation for non-female profiles', function () {
    [, $token] = nutritionProfileToken();

    auth()->forgetGuards();
    $this->withToken($token)
        ->putJson('/api/v1/member/profile/nutrition', [
            'sex' => 'male',
            'physiological_state' => 'pregnancy',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('physiological_state');
});
