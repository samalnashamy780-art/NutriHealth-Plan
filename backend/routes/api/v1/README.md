# Version 1 API routes

Laravel adds the `/api` prefix; `routes/api.php` adds `/v1`.

- `public.php` and `account.php`: `/api/v1/...`
- `member/*.php`: `/api/v1/...` (the audience is not an extra URI segment)
- `staff/*.php`: `/api/v1/staff/...`

Keep route declarations here and follow the module map in `Docs/PROJECT_TREE.md`. Add role authorization with the identity/policy layer when implementing each feature; member and staff route groups already require Sanctum authentication. These are server API routes only; they do not implement the mobile client.
