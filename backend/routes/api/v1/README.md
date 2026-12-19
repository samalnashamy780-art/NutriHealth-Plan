# Version 1 API routes

Laravel adds the `/api` prefix; `routes/api.php` adds `/v1`.

- `public.php` and `account.php`: `/api/v1/...`
- `member/*.php`: `/api/v1/...` (the audience is not an extra URI segment)
- `staff/*.php`: `/api/v1/staff/...`

Implemented staff reference-data routes currently cover measurement units, food groups, dishes, and food items. They require Sanctum authentication and apply the configured role middleware: reviewers may read; data editors and administrators may write; measurement-unit CSV imports are restricted to data editors and administrators. Food-item edits are limited to draft releases; items in other release states are read-only and can be deactivated rather than deleted, preserving their dependent records. Authentication endpoints are defined in `public.php` and `account.php`.

The other member and staff route files remain module placeholders; their existence does not imply that endpoints are implemented. Add an endpoint only with its authorization, feature tests, and matching OpenAPI contract. These are server API routes only; they do not implement the mobile client.
