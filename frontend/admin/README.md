# Nutrition Platform Admin

Standalone Flutter desktop and web-preview application for staff administration.
The project follows Presentation -> Domain -> Data -> Core boundaries.

## Implemented interfaces

- Sign-in and session handling.
- Measurement-unit list, create/update, and CSV import.
- Food-group list and management.
- Dish list and management.
- Food-item list and editor, including draft-only food-portion and nutrient-value
  management. Nutrient values show their unit, food state, gram basis, and
  source/release lineage.
- Nutrient catalog list, search/filter, and create/update.
- Nutrient and health-indicator criteria catalog, release provenance, and
  draft-only editing.
- Allergen catalog list, search/filter, create/update, and active-state management.
- Data-source catalog with bilingual filters and source metadata editing.
- Data-release catalog with draft creation, draft-only metadata updates,
  review/publication actions, validation reports, and lifecycle audit events.
- Staff audit-event browsing with release, event-type, decision, and entity filters.
- Shared Material 3 light/dark theme, status badges, page headers, cards, and
  dialogs.

These slices have Laravel API repositories and endpoints. Live browser-to-API
verification still depends on the local Laravel server and database being
available.

## Browser preview

Visual Studio's Windows C++ workload is not needed to preview the web target.

### 1. Start the Laravel API

Use the standalone PHP 8.5.13 runtime documented for this project. Start
MariaDB/XAMPP only if it is not already running. Browser preview must use the
`nutrition_platform` application database, where the persistent staff account
is stored. The `nutrition_platform_test` database is reserved for automated
tests, whose `RefreshDatabase` trait rebuilds its tables; do not run the preview
against it.

From PowerShell:

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\backend'
$env:DB_CONNECTION = 'mysql'
$env:DB_DATABASE = 'nutrition_platform'
$env:DB_URL = ''
& 'C:\Users\User\AppData\Local\Programs\PHP\8.5\php.exe' artisan serve --host=127.0.0.1 --port=8000
```

If PHP 8.5.13 is already available on `PATH`, the final command can instead
be:

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Keep this terminal running. The API should be available at
`http://127.0.0.1:8000/api/v1`.

### Temporary synthetic test seeders

To recreate and seed the separate `nutrition_platform_test` database for
temporary synthetic preview/test fixtures, run the following from the
`frontend/admin` directory:

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\frontend\admin'
Set-Location '..\..\backend'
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

This targets only `nutrition_platform_test`, not `nutrition_platform`. Synthetic
values are temporary and non-authoritative. `migrate --force` applies pending
migrations only and does not intentionally delete existing accounts or other
rows; do not use `migrate:fresh` unless you explicitly want to rebuild and
delete test database data. MariaDB/XAMPP must be running and the standalone PHP
8.5 runtime must be installed.

### Temporary synthetic application-preview data

After explicit approval and with MariaDB/XAMPP running, the complete synthetic
fixture set can be added to the application preview database. From
`frontend/admin`, move to `backend` and run:

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\frontend\admin'
Set-Location '..\..\backend'
$PhpHome = "$env:LOCALAPPDATA\Programs\PHP\8.5"
$env:PATH = "$PhpHome;$env:PATH"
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

This uses the existing guarded fixture seeder, but explicitly changes the
application database. It is for temporary local preview only; do not use it
for authoritative or clinical data, and remove the `ALLOW_SYNTHETIC_APP_SEED`
variable after the run.

### 2. Start Flutter Web

Open another PowerShell terminal and run:

```powershell
Set-Location 'D:\sam\university\L4\project\NutriHealth-Plan\frontend\admin'
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5300 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Keep this terminal running and open
`http://127.0.0.1:5300` in Chrome or Edge.

### Page links

Open the relevant screen directly:

- Sign-in: `http://127.0.0.1:5300/#/login`
- Measurement units: `http://127.0.0.1:5300/#/measurement-units`
- Food groups: `http://127.0.0.1:5300/#/food-groups`
- Dishes: `http://127.0.0.1:5300/#/dishes`
- Food items: `http://127.0.0.1:5300/#/food-items`
- Nutrient catalog: `http://127.0.0.1:5300/#/nutrients`
- Allergen catalog: `http://127.0.0.1:5300/#/allergens`
- Data sources: `http://127.0.0.1:5300/#/data-sources`
- Data releases: `http://127.0.0.1:5300/#/data-releases`
- Criteria: `http://127.0.0.1:5300/#/criteria`
- Audit events: `http://127.0.0.1:5300/#/audit-events`

To browse food nutrient values, open Food items, select a food item in a draft
release, choose Edit, then scroll to **Nutrient values**. Direct edit URLs need
an item selected from the list, so open them through the screen.

Staff data operations require a valid authenticated account with the role
allowed for that route. The browser build uses a browser-compatible HTTP client.
CSV import from a local filesystem path is supported only in desktop builds;
browser file-picker upload is not implemented yet.

The browser build was verified with `flutter build web`.

The route list and the bilingual interface design reference are maintained in
[`UI_DESIGN_SYSTEM.md`](../../Docs/Admin/UI_DESIGN_SYSTEM.md) and
[`UI_DESIGN_SYSTEM_AR.md`](../../Docs/Admin/UI_DESIGN_SYSTEM_AR.md).
Source provenance for adapted references is recorded in [`SOURCES.txt`](SOURCES.txt).

## Validate

```powershell
flutter analyze
flutter test
```

Native Windows packaging remains deferred until the Visual Studio C++ desktop
toolchain is installed:

```powershell
flutter build windows
```
