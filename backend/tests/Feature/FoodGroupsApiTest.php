<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

function foodGroupsEditorToken(): string
{
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);

    return $user->createToken('test')->plainTextToken;
}

it('creates, lists, updates, and deletes food groups', function () {
    $token = foodGroupsEditorToken();

    $parent = $this->withToken($token)->postJson('/api/v1/staff/reference/food-groups', [
        'group_code' => 'PLANTS',
        'name_ar' => 'نباتات',
        'name_en' => 'Plants',
    ]);
    $parent->assertCreated()->assertJsonPath('data.group_code', 'PLANTS');

    $child = $this->withToken($token)->postJson('/api/v1/staff/reference/food-groups', [
        'parent_group_id' => $parent->json('data.food_group_id'),
        'group_code' => 'FRUIT',
        'name_ar' => 'فاكهة',
    ]);
    $child->assertCreated();

    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/food-groups?tree=true')
        ->assertOk()
        ->assertJsonCount(1, 'data');

    $this->withToken($token)
        ->patchJson('/api/v1/staff/reference/food-groups/'.$parent->json('data.food_group_id'), [
            'name_ar' => 'نباتات محدثة',
        ])
        ->assertOk()
        ->assertJsonPath('data.name_ar', 'نباتات محدثة');

    $this->withToken($token)
        ->deleteJson('/api/v1/staff/reference/food-groups/'.$parent->json('data.food_group_id'))
        ->assertConflict();

    $this->withToken($token)
        ->deleteJson('/api/v1/staff/reference/food-groups/'.$child->json('data.food_group_id'))
        ->assertNoContent();
});

it('prevents cycles and duplicate codes', function () {
    $token = foodGroupsEditorToken();

    $parent = $this->withToken($token)->postJson('/api/v1/staff/reference/food-groups', [
        'group_code' => 'PARENT',
        'name_ar' => 'أصل',
    ]);
    $child = $this->withToken($token)->postJson('/api/v1/staff/reference/food-groups', [
        'parent_group_id' => $parent->json('data.food_group_id'),
        'group_code' => 'CHILD',
        'name_ar' => 'فرع',
    ]);

    $this->withToken($token)
        ->patchJson('/api/v1/staff/reference/food-groups/'.$parent->json('data.food_group_id'), [
            'parent_group_id' => $child->json('data.food_group_id'),
        ])
        ->assertUnprocessable();

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/food-groups', [
            'group_code' => 'PARENT',
            'name_ar' => 'تكرار',
        ])
        ->assertUnprocessable();
});

it('enforces food-group role permissions', function () {
    $reviewer = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'reviewer',
    ]);

    $this->withToken($reviewer->createToken('test')->plainTextToken)
        ->getJson('/api/v1/staff/reference/food-groups')
        ->assertOk();

    $this->withToken($reviewer->createToken('test')->plainTextToken)
        ->postJson('/api/v1/staff/reference/food-groups', [
            'group_code' => 'FORBIDDEN',
            'name_ar' => 'ممنوع',
        ])
        ->assertForbidden();
});
