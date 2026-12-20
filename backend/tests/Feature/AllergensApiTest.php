<?php

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;
use Illuminate\Support\Facades\DB;

uses(DatabaseTransactions::class);

function allergensToken(string $role): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => $role,
    ]);

    return $user->createToken('test')->plainTextToken;
}

it('lists creates shows and updates allergens', function () {
    $token = allergensToken('data_editor');

    $created = $this->withToken($token)
        ->postJson('/api/v1/staff/reference/allergens', [
            'allergen_code' => 'TEST_ALLERGEN',
            'name_ar' => 'مسبّب اختبار',
            'name_en' => 'Test allergen',
            'description' => 'Synthetic test record.',
            'is_active' => true,
        ]);
    $created->assertCreated()
        ->assertJsonPath('data.allergen_code', 'TEST_ALLERGEN')
        ->assertJsonPath('data.name_ar', 'مسبّب اختبار')
        ->assertJsonPath('data.is_active', true);

    $id = $created->json('data.allergen_id');

    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/allergens?search=TEST_ALLERGEN')
        ->assertOk()
        ->assertJsonPath('data.0.allergen_id', $id);

    $this->withToken($token)
        ->getJson("/api/v1/staff/reference/allergens/{$id}")
        ->assertOk();

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/allergens/{$id}", [
            'name_en' => 'Updated test allergen',
            'is_active' => false,
        ])
        ->assertOk()
        ->assertJsonPath('data.name_en', 'Updated test allergen')
        ->assertJsonPath('data.is_active', false);

    expect(DB::table('allergens')->where('allergen_id', $id)->value('name_en'))
        ->toBe('Updated test allergen');
});

it('validates allergen codes and names', function () {
    $token = allergensToken('data_editor');

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/allergens', [
            'allergen_code' => 'lowercase',
            'name_ar' => 'مسبّب اختبار',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('allergen_code');

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/allergens', [
            'allergen_code' => 'VALID_CODE',
        ])
        ->assertUnprocessable()
        ->assertJsonValidationErrors('name_ar');
});

it('allows reviewers to read allergens but denies writes', function () {
    $reviewerToken = allergensToken('reviewer');

    $this->withToken($reviewerToken)
        ->getJson('/api/v1/staff/reference/allergens')
        ->assertOk();

    $this->withToken($reviewerToken)
        ->postJson('/api/v1/staff/reference/allergens', [
            'name_ar' => 'مسبّب',
        ])
        ->assertForbidden();
});
