<p align="center"><a href="https://laravel.com" target="_blank"><img src="https://raw.githubusercontent.com/laravel/art/master/logo-lockup/5%20SVG/2%20CMYK/1%20Full%20Color/laravel-logolockup-cmyk-red.svg" width="400" alt="Laravel Logo"></a></p>

<p align="center">
<a href="https://github.com/laravel/framework/actions"><img src="https://github.com/laravel/framework/workflows/tests/badge.svg" alt="Build Status"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/dt/laravel/framework" alt="Total Downloads"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/v/laravel/framework" alt="Latest Stable Version"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/l/laravel/framework" alt="License"></a>
</p>

## Nutrition Platform API

This directory contains the Laravel 13 Central Server API. Its module boundaries, routes, naming conventions, and layering are defined in [`Docs/PROJECT_TREE.md`](../Docs/PROJECT_TREE.md). Implement that blueprint incrementally; it is not a request to generate every proposed file at once. The Flutter desktop UI will be specified separately.

The project uses standalone PHP 8.5+ and Composer, separate from XAMPP's PHP runtime. On Windows PowerShell, add the standalone PHP directory to the current terminal session and run Composer through its PHAR:

```powershell
$PhpHome = "$env:LOCALAPPDATA\Programs\PHP\8.5"
$env:PATH = "$PhpHome;$env:PATH"
php artisan --version
php "$PhpHome\composer.phar" validate
php artisan test
```

Configure `.env` for the local XAMPP MariaDB instance. The database name is `nutrition_platform`; use local credentials only in `.env`, which must not be committed. Laravel migrations own application table and constraint changes. The mobile app and its local database are out of scope.

The test suite targets a separate MariaDB database named `nutrition_platform_test`. Create that empty database once in XAMPP/phpMyAdmin before running `php artisan test`; never point the test connection at `nutrition_platform`. Tests run the migrations against the test database. Setup scripts intentionally do not run migrations automatically.

### Temporary synthetic development data

The guarded synthetic seeder only permits the separate
`nutrition_platform_test` database on the confirmed local MariaDB 10.4.32
instance. It does not seed `nutrition_platform`.

PowerShell from `backend/`:

```powershell
$PhpHome = "$env:LOCALAPPDATA\Programs\PHP\8.5"
$env:PATH = "$PhpHome;$env:PATH"
$env:APP_ENV = 'testing'
$env:DB_CONNECTION = 'mysql'
$env:DB_DATABASE = 'nutrition_platform_test'
$env:DB_URL = ''
php artisan migrate --force
php artisan db:seed --class="Database\Seeders\Synthetic\SyntheticDevelopmentSeeder"
Remove-Item Env:APP_ENV
Remove-Item Env:DB_CONNECTION
Remove-Item Env:DB_DATABASE
Remove-Item Env:DB_URL
```

`migrate --force` applies pending migrations only and does not intentionally
delete existing accounts or other rows. Do not use `migrate:fresh` unless the
test database should be rebuilt and its data removed. Synthetic values are
temporary, non-authoritative fixtures and must not be published or used
clinically.

To add the complete synthetic fixture set to the application preview database,
explicitly opt in with `ALLOW_SYNTHETIC_APP_SEED=1` and select
`nutrition_platform`:

```powershell
$env:APP_ENV = 'local'
$env:DB_CONNECTION = 'mysql'
$env:DB_DATABASE = 'nutrition_platform'
$env:DB_URL = ''
$env:ALLOW_SYNTHETIC_APP_SEED = '1'
php artisan db:seed --class="Database\Seeders\Synthetic\SyntheticDevelopmentSeeder"
Remove-Item Env:ALLOW_SYNTHETIC_APP_SEED
Remove-Item Env:APP_ENV
Remove-Item Env:DB_CONNECTION
Remove-Item Env:DB_DATABASE
Remove-Item Env:DB_URL
```

This is temporary local-preview use only and must not be treated as
authoritative or clinical data.

The calculation and criteria engines are documented in [`docs/calculation-engine.md`](docs/calculation-engine.md). Focused engine tests can be run with `php artisan test --filter=NutritionEngineTest`.

The member plans API currently supports creating draft plans and listing or
viewing plans owned by the authenticated member. Its contract is in
[`docs/api/openapi.yaml`](docs/api/openapi.yaml); focused coverage is run with
`php artisan test --filter=NutritionPlansApiTest` and
`php artisan test --filter=PlanMealsApiTest`. Draft-owned meal and nested
meal-item CRUD is implemented. Plan lifecycle transitions, generation,
snapshots, and tracking are not implemented yet.

## About Laravel

Laravel is a web application framework with expressive, elegant syntax. We believe development must be an enjoyable and creative experience to be truly fulfilling. Laravel takes the pain out of development by easing common tasks used in many web projects, such as:

- [Simple, fast routing engine](https://laravel.com/docs/routing).
- [Powerful dependency injection container](https://laravel.com/docs/container).
- Multiple back-ends for [session](https://laravel.com/docs/session) and [cache](https://laravel.com/docs/cache) storage.
- Expressive, intuitive [database ORM](https://laravel.com/docs/eloquent).
- Database agnostic [schema migrations](https://laravel.com/docs/migrations).
- [Robust background job processing](https://laravel.com/docs/queues).
- [Real-time event broadcasting](https://laravel.com/docs/broadcasting).

Laravel is accessible, powerful, and provides tools required for large, robust applications.

## Learning Laravel

Laravel has the most extensive and thorough [documentation](https://laravel.com/docs) and video tutorial library of all modern web application frameworks, making it a breeze to get started with the framework.

In addition, [Laracasts](https://laracasts.com) contains thousands of video tutorials on a range of topics including Laravel, modern PHP, unit testing, and JavaScript. Boost your skills by digging into our comprehensive video library.

You can also watch bite-sized lessons with real-world projects on [Laravel Learn](https://laravel.com/learn), where you will be guided through building a Laravel application from scratch while learning PHP fundamentals.

## Agentic Development

Laravel's predictable structure and conventions make it ideal for AI coding agents like Claude Code, Cursor, and GitHub Copilot. Install [Laravel Boost](https://laravel.com/docs/ai) to supercharge your AI workflow:

```bash
composer require laravel/boost --dev

php artisan boost:install
```

Boost provides your agent 15+ tools and skills that help agents build Laravel applications while following best practices.

## Contributing

Thank you for considering contributing to the Laravel framework! The contribution guide can be found in the [Laravel documentation](https://laravel.com/docs/contributions).

## Code of Conduct

In order to ensure that the Laravel community is welcoming to all, please review and abide by the [Code of Conduct](https://laravel.com/docs/contributions#code-of-conduct).

## Security Vulnerabilities

If you discover a security vulnerability within Laravel, please send an e-mail to Taylor Otwell via [taylor@laravel.com](mailto:taylor@laravel.com). All security vulnerabilities will be promptly addressed.

## License

The Laravel framework is open-sourced software licensed under the [MIT license](https://opensource.org/licenses/MIT).
