<?php

use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

uses(RefreshDatabase::class);

it('creates the project account table without a default users table', function () {
    expect(Schema::hasTable('app_users'))->toBeTrue()
        ->and(Schema::hasTable('users'))->toBeFalse();

    $userId = DB::table('app_users')->insertGetId([
        'full_name' => 'Test Member',
        'email' => 'member@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');

    $user = DB::table('app_users')->where('user_id', $userId)->first();

    expect($user->account_role)->toBe('member')
        ->and($user->account_status)->toBe('active');

    $phoneOnlyUserId = DB::table('app_users')->insertGetId([
        'full_name' => 'Phone Member',
        'phone' => '+15550000001',
        'password_hash' => 'not-a-real-password-hash',
    ], 'user_id');

    expect(DB::table('app_users')->where('user_id', $phoneOnlyUserId)->value('phone'))
        ->toBe('+15550000001');
});

it('requires at least an email address or phone number', function () {
    expect(fn () => DB::table('app_users')->insert([
        'full_name' => 'No Contact',
        'password_hash' => 'not-a-real-password-hash',
    ]))->toThrow(QueryException::class);
});

it('rejects account roles outside the project vocabulary', function () {
    expect(fn () => DB::table('app_users')->insert([
        'full_name' => 'Invalid Role',
        'email' => 'invalid-role@example.test',
        'password_hash' => 'not-a-real-password-hash',
        'account_role' => 'owner',
    ]))->toThrow(QueryException::class);
});

it('rejects account statuses outside the project vocabulary', function () {
    expect(fn () => DB::table('app_users')->insert([
        'full_name' => 'Invalid Status',
        'email' => 'invalid-status@example.test',
        'password_hash' => 'not-a-real-password-hash',
        'account_status' => 'deleted',
    ]))->toThrow(QueryException::class);
});

it('enforces unique email and phone indexes', function () {
    DB::table('app_users')->insert([
        'full_name' => 'First Member',
        'email' => 'duplicate@example.test',
        'phone' => '+15550000002',
        'password_hash' => 'not-a-real-password-hash',
    ]);

    expect(fn () => DB::table('app_users')->insert([
        'full_name' => 'Duplicate Email',
        'email' => 'duplicate@example.test',
        'password_hash' => 'not-a-real-password-hash',
    ]))->toThrow(QueryException::class);

    expect(fn () => DB::table('app_users')->insert([
        'full_name' => 'Duplicate Phone',
        'email' => 'unique@example.test',
        'phone' => '+15550000002',
        'password_hash' => 'not-a-real-password-hash',
    ]))->toThrow(QueryException::class);
});
