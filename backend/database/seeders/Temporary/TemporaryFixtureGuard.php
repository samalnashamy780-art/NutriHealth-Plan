<?php

namespace Database\Seeders\Temporary;

use Illuminate\Support\Facades\DB;
use RuntimeException;

final class TemporaryFixtureGuard
{
    public static function assertSafeDatabase(): void
    {
        if (! app()->environment('testing')) {
            throw new RuntimeException('Temporary fixture seeders require APP_ENV=testing.');
        }

        $connection = DB::connection();

        if ($connection->getDatabaseName() !== 'nutrition_platform_test') {
            throw new RuntimeException('Refusing to seed a database other than nutrition_platform_test.');
        }

        $version = (string) DB::scalar('SELECT VERSION()');

        if (! str_contains($version, '10.4.32-MariaDB')) {
            throw new RuntimeException("Refusing unexpected database server: {$version}");
        }

        if ((int) DB::scalar('SELECT @@FOREIGN_KEY_CHECKS') !== 1) {
            throw new RuntimeException('Foreign-key checks must remain enabled.');
        }
    }
}
