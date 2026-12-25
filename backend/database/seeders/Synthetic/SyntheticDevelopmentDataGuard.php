<?php

namespace Database\Seeders\Synthetic;

use Illuminate\Support\Facades\DB;
use RuntimeException;

final class SyntheticDevelopmentDataGuard
{
    public static function assertSafeDatabase(): void
    {
        $connectionName = (string) config('database.default');

        if (! in_array($connectionName, ['mysql', 'mariadb'], true)) {
            throw new RuntimeException('Refusing to seed: the default connection must be local MySQL/MariaDB.');
        }

        $connectionConfig = (array) config("database.connections.{$connectionName}");

        if (! empty($connectionConfig['url'])) {
            throw new RuntimeException('Refusing URL-based database connections for synthetic seeding.');
        }

        if (! in_array($connectionConfig['host'] ?? null, ['127.0.0.1', 'localhost'], true)) {
            throw new RuntimeException('Refusing to seed: the database host must be the local machine.');
        }

        $connection = DB::connection($connectionName);

        $databaseName = (string) $connection->getDatabaseName();
        $allowApplicationSeed = getenv('ALLOW_SYNTHETIC_APP_SEED') === '1';

        if ($databaseName === 'nutrition_platform') {
            if (! $allowApplicationSeed) {
                throw new RuntimeException(
                    'Refusing to seed application database; set ALLOW_SYNTHETIC_APP_SEED=1 explicitly.',
                );
            }
        } elseif ($databaseName !== 'nutrition_platform_test') {
            throw new RuntimeException(
                'Refusing to seed: DB_DATABASE must be nutrition_platform_test or explicitly allowed nutrition_platform.',
            );
        }

        if ($allowApplicationSeed && $databaseName !== 'nutrition_platform') {
            throw new RuntimeException(
                'ALLOW_SYNTHETIC_APP_SEED=1 may only be used with nutrition_platform.',
            );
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
