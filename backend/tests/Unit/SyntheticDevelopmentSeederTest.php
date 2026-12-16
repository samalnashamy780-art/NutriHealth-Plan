<?php

use Database\Factories\SyntheticFixtureFactory;
use Database\Seeders\Synthetic\FixtureRecord;
use Database\Seeders\Synthetic\SyntheticDevelopmentDataGuard;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

uses(TestCase::class);

it('creates an unsaved model for the requested table and primary key', function () {
    $model = (new SyntheticFixtureFactory(
        'app_users',
        'user_id',
        fn ($faker): array => ['full_name' => 'SYNTHETIC TEST'],
    ))->make();

    expect($model)
        ->toBeInstanceOf(FixtureRecord::class)
        ->and($model->getTable())->toBe('app_users')
        ->and($model->getKeyName())->toBe('user_id')
        ->and($model->exists)->toBeFalse();
});

it('refuses a database other than the dedicated test database before querying server details', function () {
    DB::shouldReceive('connection')
        ->once()
        ->with('mysql')
        ->andReturn(new class
        {
            public function getDatabaseName(): string
            {
                return 'nutrition_platform';
            }
        });

    DB::shouldReceive('scalar')->never();

    expect(fn () => SyntheticDevelopmentDataGuard::assertSafeDatabase())
        ->toThrow(RuntimeException::class, 'DB_DATABASE must be nutrition_platform_test');
});

it('refuses a non-local database host before opening a database connection', function () {
    config()->set('database.default', 'mysql');
    config()->set('database.connections.mysql.host', 'database.example.test');
    config()->set('database.connections.mysql.url', null);

    DB::shouldReceive('connection')->never();

    expect(fn () => SyntheticDevelopmentDataGuard::assertSafeDatabase())
        ->toThrow(RuntimeException::class, 'database host must be the local machine');
});

it('refuses an unexpected database server version', function () {
    DB::shouldReceive('connection')
        ->once()
        ->with('mysql')
        ->andReturn(new class
        {
            public function getDatabaseName(): string
            {
                return 'nutrition_platform_test';
            }
        });

    DB::shouldReceive('scalar')
        ->once()
        ->with('SELECT VERSION()')
        ->andReturn('11.4.0-MariaDB');

    expect(fn () => SyntheticDevelopmentDataGuard::assertSafeDatabase())
        ->toThrow(RuntimeException::class, 'Refusing unexpected database server');
});
