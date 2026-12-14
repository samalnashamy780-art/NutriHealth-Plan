---
name: nutrition-platform
description: Project-specific implementation guide for the MariaDB server database, Laravel REST API, Flutter desktop dashboard, or cross-layer integration. Covers C4 architecture, schema constraints, domain rules, staged delivery, testing, and progress tracking.
---

# Nutrition Platform Project Skill

## 1. Project Purpose

Build the database, Laravel backend, and Flutter desktop administration/review application for a nutrition planning platform.

The platform manages:

- user and staff identities;
- health and dietary profiles;
- health conditions, observations, indicators, and stages;
- foods, nutrients, portions, allergens, dishes, and recipes;
- data sources, releases, approvals, audit history, and publication;
- nutrient and indicator criteria;
- generated diet plans, meal items, substitutions, and adherence;
- synchronization-facing published data.

The mobile application and its SQLite database are represented in the C4 models for architectural context only; do not implement either. The implementation scope requested for this project is:

1. relational database;
2. Laravel backend;
3. Flutter desktop application for administrators and reviewers;
4. integration verification across the database, Laravel backend, and Flutter desktop application.

## 2. Source-of-Truth Files

- `nutrition_platform_schema_v1_9_final.sql`: canonical relational schema supplied for the database.
- `Docs/منظومة إدارة النظام الغذائي.md`: detailed Arabic functional and non-functional requirements; preserve it as a reference and report conflicts with later confirmed scope or implementation decisions.
- `Docs/PROJECT_TREE.md`: detailed proposed Laravel API project tree; follow its module boundaries, layering, naming, routing, and testing conventions when implementing the server.
- `Docs/Admin/ADMIN_REBUILD_PLAN.md`: proposed standalone Flutter administration app architecture, file tree, feature responsibilities, API coverage, and build order. Treat it as a frontend blueprint, not as implemented code or a substitute for the API contract.
- `Docs/Admin/scaffold_admin.sh`: helper for creating the plan's empty Flutter file skeleton. Inspect and run it only after `flutter create` and only against a confirmed standalone Flutter project root; do not run it at the Laravel repository root.
- `C4/C1/c1-system-context.mmd`: system context.
- `C4/C2/c2-containers.mmd`: containers and major runtime relationships.
- `C4/C3/api/c3-central-server-api-refined.mmd`: proposed Laravel components.
- `C4/C3/Admin/c3-admin-review-dashboard.mmd`: Flutter desktop presentation/domain/data/core components.
- `C4/C3/User/c3-mobile-application.mmd`: mobile architecture context; do not implement it during the desktop phase.
- `C4/**/c4_model.json`: machine-readable C4 element and relationship descriptions.
- `PROJECT_PROGRESS.md`: implementation status and phase gates.

When diagrams, supplied SQL, detailed requirements, and confirmed decisions differ, report the mismatch and do not silently choose one. Use the existing XAMPP MariaDB 10.4.32 local instance; no database-server upgrade is planned. Laravel migrations are the source of truth for creating and changing the application schema; MariaDB still parses and enforces the SQL and constraints emitted by those migrations. Preserve `nutrition_platform_schema_v1_9_final.sql` as the supplied MySQL-compatible reference, but adapt unsupported functions rather than executing it unchanged. The two `JSON_SCHEMA_VALID` rules must be enforced by Laravel request/domain validation because MariaDB 10.4.32 does not provide that function; `REGEXP_LIKE` checks also need MariaDB-compatible expressions. MariaDB 10.4 normalizes the source's descending release-status index to ascending; verify query plans where index order matters. The detailed requirements document specifies MySQL 8.0.16 or later (DAT-02); compatibility of its database requirements with the confirmed MariaDB 10.4.32 setup must be reviewed and documented, not assumed. The cloud database version must be confirmed before deployment. Although the requirements document describes mobile and SQLite functionality, the mobile app and its local database remain out of implementation scope; their C4 entries are architectural context only.

Treat `Docs/PROJECT_TREE.md` as the structural blueprint for the Laravel API, implementing the documented module/layer boundaries and architecture-test intent in coherent vertical slices rather than treating its proposed file inventory as already implemented. Its MySQL 8.0.16+ assumption does not override the confirmed MariaDB 10.4.32 decision; validate or adapt database-specific details. Client-only Flutter/mobile items remain outside the server implementation scope.

The Laravel API scaffold lives in `backend/` and targets Laravel 13 with standalone PHP 8.5.13 CLI. Use that runtime for Composer and Artisan; keep it separate from XAMPP's PHP 8.2.12 and leave the XAMPP MariaDB 10.4.32 server unchanged.

## 3. Architecture

### Database

- Preserve all supplied domains and referential constraints.
- Match the supplied schema's signed `BIGINT` primary and foreign keys; do not use Laravel's unsigned `id()`/`foreignId()` defaults where they would change the column type.
- Keep enum-like values in Laravel validation and database constraints consistent.
- Use Laravel request/domain validation for rules not supported by the selected MariaDB version; Eloquent maps and persists data but is not itself a validation layer.
- Store secrets and plain passwords nowhere in the database.
- Prefer soft access control over permanent deletion for accounts and released records.
- Preserve audit history and data-release lineage.
- Treat `data_release_id`, publication status, and review status as governance boundaries.
- Do not expose draft or rejected reference data through normal planning/synchronization endpoints.

### Laravel Best Practices

Use Laravel conventions and clean boundaries:

- thin controllers;
- Form Requests for validation;
- dedicated Actions/Services for complex domain operations;
- Eloquent models or query builders only in appropriate persistence layers;
- API Resources for stable response contracts;
- Policies and Gates for authorization;
- domain exceptions with centralized API error handling;
- transactions for publish, review, and plan mutation operations;
- jobs and queues for release builds and heavy tasks;
- queues only for work that is genuinely asynchronous;
- feature tests for user-visible behavior;
- unit tests for calculation and rule engines;
- OpenAPI documentation generated or maintained as part of the API contract;
- environment-based configuration and no credentials in source control;
- migrations and seeders for schema ownership;
- idempotency for synchronization and mutating operations where retries are possible.

Laravel 13 best practices source: https://github.com/AsyrafHussin/agent-skills/tree/main/skills/laravel-best-practices

Apply the supplied guide's critical priorities in this order:

1. architecture and structure;
2. Eloquent and database patterns;
3. controllers and routing;
4. form requests and validation;
5. security;
6. performance;
7. API design.

The reference guide targets Laravel 13 and PHP 8.3+. Confirm exact installed versions before generating a Laravel project.

### Flutter Desktop

Use Presentation -> Domain -> Data -> Core separation:

- Presentation: screens and state holders.
- Domain: entities, use cases, repository contracts; pure Dart and framework-independent.
- Data: repository implementations, DTO/mappers, API clients.
- Core: session/token storage and shared API infrastructure.

Follow `Docs/Admin/ADMIN_REBUILD_PLAN.md` for the proposed staff-only, online Flutter architecture: feature-first modules under `features/admin`, each split into `domain`, `application`, `data`, and `presentation`; use Cubit (`flutter_bloc`), `go_router`, one Dio client behind `ApiConsumer`, and constructor-injected dependencies from the composition root. The plan's library choices are assumptions, not confirmed decisions. Its route counts and endpoint mappings derive from the proposed `Docs/PROJECT_TREE.md`, not implemented routes; the current backend route files are placeholders, and `backend/docs/api/openapi.yaml` and `backend/config/roles.php` do not yet exist. Treat those mappings as provisional, derive persisted fields from the canonical SQL schema, and reconcile paths, payloads, permissions, idempotency, job status and errors with the implemented Laravel contract before implementing features. Keep Flutter Domain imports limited to the pure-Dart `lib/domain/shared` kernel; do not import `core/admin`.

The plan explicitly excludes a local database and member/data-collection features. Its scaffold script creates 563 empty files and does not overwrite existing files; it generates no implementation. Do not execute it automatically or target the mixed Laravel repository root.

## 4. Core Domain Rules

- `app_users` must have at least email or phone.
- Use the project `app_users` table, not Laravel's scaffold `users` table; never run the scaffold users migration.
- Account roles: `member`, `data_editor`, `reviewer`, `administrator`.
- Account statuses: `active`, `suspended`, `pending`, `closed`.
- A physiological state other than `none` requires a female sex.
- Allergies use the allergen relationship; health-condition category and allergen presence must remain consistent.
- Health observations must match the indicator value kind and unit/measure shape.
- Nutrient and indicator criteria belong to data releases.
- A criterion is either nutrient-based or indicator-based, never both and never neither.
- Criteria conditions use `all` or `any` matching rules.
- Published releases require `published_at`.
- Published and archived releases must not revert to unpublished state inconsistently.
- Plan items represent either a food or a recipe, not both.
- Actual tracking values are required only for consumed or partial records.
- Recipe ingredients must resolve to weight grams and preserve sequence order.
- Audit events must preserve actor, entity, before/after data, and timestamps.

These rules are examples, not replacements for the constraints in the SQL file.

## 5. Implementation Workflow

### Strict Stage and Approval Rule

- Work on one authorized stage at a time. Completing a stage is not permission to start the next; stop after reporting its results and wait for the user's explicit approval.
- Before each stage, inspect the current repository and relevant artifacts. Stay within that stage's scope; do not implement later-stage work as a shortcut.
- A stage passes only when its implementation, focused tests, and applicable integration checks pass. If a required check fails, remain in the stage, diagnose it, and retest.
- After each stage, update both `PROJECT_PROGRESS.md` and `PROJECT_PROGRESS_AR.md` with status, scope, commands and actual test results, integration evidence, risks/blockers, and the next proposed stage.
- The stage report lists changed files, passed/failed/skipped checks, unresolved issues, acceptance status, and the next stage. Do not commit or push unless separately requested.

### Project-Specific Staged Sequence

0. **Read-only assessment:** inventory the current database, Laravel and Flutter structures, tool versions, migrations, tests, JSON fields, and existing integration. Make no changes; report findings and wait for approval to begin Stage 1.
1. **Database integrity:** review all source migrations and relationships against the canonical schema, then verify constraints and migration status on the designated MariaDB 10.4 test database. Change schema only for a demonstrated defect.
2. **Laravel JSON validation:** inspect every JSON column. Enforce the supplied schemas for `plan_meal_items.planned_nutrients` and `nutrient_criteria.applicability_conditions` with reusable Laravel validation and focused tests. Treat `data_audit_events.old_data` and `new_data` as entity snapshots; do not invent a fixed shape absent a domain contract. Test validators and database persistence in this stage; defer full HTTP request-to-database tests until the corresponding endpoint exists in Stage 7.
3. **Verified reference seed data:** add only data with an approved, traceable source; make seeders idempotent and safe to rerun. The supplied SQL is schema-only and contains no seed dataset. Align the default Laravel `DatabaseSeeder`/`UserFactory` with `app_users` before seeding, and do not invent nutrition values. If an authoritative dataset is unavailable, report the stage as blocked rather than fabricate data.
4. **Database foundation closure:** report migration, integrity, JSON-validation, seed, and MariaDB test evidence. Do not declare closure while a required test or approved seed requirement is unresolved; stop and await explicit approval before API design.
5. **API contract:** define OpenAPI for authentication and one selected vertical slice only. Reconcile it with the actual schema, validation, approved reference data, and user needs; present it for approval before implementation.
6. **Sanctum:** after contract approval, implement the selected token/session pattern and authorization foundation with focused authentication tests; stop for approval.
7. **First API slice:** implement only the approved slice, including request-to-database feature tests, authorization, stable responses, and contract verification; stop for approval before Flutter integration.
8. **Flutter foundation (separate authorization):** start only after explicit user approval as an independent workstream. It may run in parallel with backend stages only when separately authorized and wire-independent. Build the shell and internal boundaries only; no feature screens, speculative DTOs, repositories, or endpoints.
9. **First-slice integration:** begin only after the API slice passes and the Flutter foundation is approved and ready. Integrate and test the actual request/response flow, then stop for approval before another feature slice.

After the first integrated slice, continue domain work incrementally (reference data, health profiles, catalogs, governance and criteria, plans, and synchronization as in scope). Extend OpenAPI with each approved feature; never implement the full proposed route/file inventory in one pass. Do not invent wire shapes or data to bypass a blocker.

## 6. Testing Standard

Minimum expectations:

- migrations can create and roll back the database baseline;
- unique constraints and check constraints are covered by database tests or intentional integration tests;
- Laravel feature tests cover authorization, validation, happy path, and failure path;
- Policies deny cross-user and wrong-role access;
- transaction tests cover approval, rejection, publication, and audit behavior;
- calculation engines use deterministic fixtures and edge cases;
- Flutter repositories and use cases have focused tests;
- widget tests cover critical forms and review decisions;
- API contract tests verify JSON shapes and HTTP status codes;
- integration tests verify database -> API -> desktop data flow.

## 7. Integration Rules

- Maintain a versioned OpenAPI contract.
- Use one documented JSON naming convention across Laravel and Dart.
- Add pagination and filtering consistently.
- Map validation and authorization failures to stable API responses.
- Preserve server authority for approval, publication, calculation, and criteria evaluation.
- Desktop clients must not calculate or enforce publication-sensitive rules locally except for presentation-level validation.
- Cross-layer changes require migrations, resources, tests, and dashboard/API clients to move together.

## 8. Git and Working-Tree Rules

- Commit coherent vertical slices only.
- Push only after the user asks for a GitHub push or when a phase is complete and the agreed flow begins.
- Never include `.env`, credentials, database dumps containing real data, or generated secrets.
- Summarize every completed phase in `PROJECT_PROGRESS.md`.
- If the repository is not yet initialized locally, inspect Git availability and ask before adding a remote or creating commits.
