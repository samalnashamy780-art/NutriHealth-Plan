<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;

uses(RefreshDatabase::class);

it('lists measurement units for an authenticated account', function () {
    DB::table('measurement_units')->insert([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'name_en' => 'gram',
        'symbol' => 'g',
        'dimension' => 'mass',
        'factor_to_base' => 1,
        'base_unit_code' => 'g',
        'is_active' => true,
    ]);

    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);
    $token = $user->createToken('test')->plainTextToken;

    $this->withToken($token)
        ->getJson('/api/v1/staff/reference/measurement-units?per_page=25')
        ->assertOk()
        ->assertJsonPath('data.0.unit_code', 'g')
        ->assertJsonStructure([
            'data' => [[
                'unit_id',
                'unit_code',
                'name_ar',
                'name_en',
                'symbol',
                'dimension',
                'factor_to_base',
                'base_unit_code',
                'is_active',
                'created_at',
                'updated_at',
            ]],
            'meta' => ['current_page', 'per_page', 'total', 'last_page'],
        ]);
});

it('requires authentication to list measurement units', function () {
    $this->getJson('/api/v1/staff/reference/measurement-units')
        ->assertUnauthorized();
});

it('creates and updates a measurement unit for an authenticated account', function () {
    DB::table('measurement_units')->insert([
        'unit_code' => 'g',
        'name_ar' => 'جرام',
        'symbol' => 'g',
        'dimension' => 'mass',
        'factor_to_base' => 1,
        'base_unit_code' => 'g',
        'is_active' => true,
    ]);

    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);
    $token = $user->createToken('test')->plainTextToken;

    $create = $this->withToken($token)->postJson('/api/v1/staff/reference/measurement-units', [
        'unit_code' => 'kg',
        'name_ar' => 'كيلوجرام',
        'name_en' => 'kilogram',
        'symbol' => 'kg',
        'dimension' => 'mass',
        'factor_to_base' => 1000,
        'base_unit_code' => 'g',
        'is_active' => true,
    ]);

    $create->assertCreated()
        ->assertJsonPath('data.unit_code', 'kg');

    $unitId = $create->json('data.unit_id');

    $this->withToken($token)
        ->patchJson("/api/v1/staff/reference/measurement-units/{$unitId}", [
            'name_ar' => 'كيلوغرام',
            'is_active' => false,
        ])
        ->assertOk()
        ->assertJsonPath('data.name_ar', 'كيلوغرام')
        ->assertJsonPath('data.is_active', false);
});

it('rejects a base unit that does not exist in the selected dimension', function () {
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);
    $token = $user->createToken('test')->plainTextToken;

    $this->withToken($token)
        ->postJson('/api/v1/staff/reference/measurement-units', [
            'unit_code' => 'kg',
            'name_ar' => 'كيلوجرام',
            'symbol' => 'kg',
            'dimension' => 'mass',
            'factor_to_base' => 1000,
            'base_unit_code' => 'missing',
        ])
        ->assertUnprocessable();
});

it('imports measurement units atomically and supports reruns', function () {
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);
    $token = $user->createToken('test')->plainTextToken;
    $csv = implode(PHP_EOL, [
        'unit_code,name_ar,name_en,symbol,dimension,factor_to_base,base_unit_code,is_active',
        'g,جرام,gram,g,mass,1,g,true',
        'kg,كيلوجرام,kilogram,kg,mass,1000,g,true',
    ]);

    $file = UploadedFile::fake()->createWithContent('units.csv', $csv);
    $this->withToken($token)
        ->post('/api/v1/staff/reference/measurement-units/import', ['file' => $file], [
            'Accept' => 'application/json',
        ])
        ->assertOk()
        ->assertJsonPath('data.accepted_rows', 2)
        ->assertJsonPath('data.inserted_rows', 2)
        ->assertJsonPath('data.updated_rows', 0)
        ->assertJsonPath('data.rejected_rows', 0);

    $csvUpdate = implode(PHP_EOL, [
        'unit_code,name_ar,name_en,symbol,dimension,factor_to_base,base_unit_code,is_active',
        'g,جرام محدث,gram,g,mass,1,g,true',
        'kg,كيلوجرام محدث,kilogram,kg,mass,1000,g,false',
    ]);
    $fileUpdate = UploadedFile::fake()->createWithContent('units.csv', $csvUpdate);
    $this->withToken($token)
        ->post('/api/v1/staff/reference/measurement-units/import', ['file' => $fileUpdate], [
            'Accept' => 'application/json',
        ])
        ->assertOk()
        ->assertJsonPath('data.inserted_rows', 0)
        ->assertJsonPath('data.updated_rows', 2);

    expect(DB::table('measurement_units')->where('unit_code', 'kg')->value('name_ar'))
        ->toBe('كيلوجرام محدث');
});

it('rejects invalid CSV headers without importing rows', function () {
    $user = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);
    $token = $user->createToken('test')->plainTextToken;
    $file = UploadedFile::fake()->createWithContent(
        'units.csv',
        'wrong_header,name_ar'.PHP_EOL.'g,جرام',
    );

    $this->withToken($token)
        ->post('/api/v1/staff/reference/measurement-units/import', ['file' => $file], [
            'Accept' => 'application/json',
        ])
        ->assertUnprocessable();

    expect(DB::table('measurement_units')->count())->toBe(0);
});

it('allows staff roles to read units and denies member accounts', function () {
    $reviewer = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'reviewer',
    ]);

    $this->withToken($reviewer->createToken('test')->plainTextToken)
        ->getJson('/api/v1/staff/reference/measurement-units')
        ->assertOk();

    $member = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'member',
    ]);
    expect($member->account_role)->toBe('member');

    auth()->forgetGuards();
    $this->withToken($member->createToken('test')->plainTextToken)
        ->getJson('/api/v1/staff/reference/measurement-units')
        ->assertForbidden();
});

it('allows editors to write units and denies reviewers', function () {
    $editor = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'data_editor',
    ]);

    $this->withToken($editor->createToken('test')->plainTextToken)
        ->postJson('/api/v1/staff/reference/measurement-units', [
            'unit_code' => 'g',
            'name_ar' => 'جرام',
            'symbol' => 'g',
            'dimension' => 'mass',
            'factor_to_base' => 1,
            'base_unit_code' => 'g',
        ])
        ->assertCreated();

    $reviewer = User::factory()->create([
        'account_status' => 'active',
        'account_role' => 'reviewer',
    ]);
    expect($reviewer->account_role)->toBe('reviewer');

    auth()->forgetGuards();
    $this->withToken($reviewer->createToken('test')->plainTextToken)
        ->postJson('/api/v1/staff/reference/measurement-units', [
            'unit_code' => 'kg',
            'name_ar' => 'كيلوجرام',
            'symbol' => 'kg',
            'dimension' => 'mass',
            'factor_to_base' => 1000,
            'base_unit_code' => 'g',
        ])
        ->assertForbidden();
});
