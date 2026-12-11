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
- `C4/C1/c1-system-context.mmd`: system context.
- `C4/C2/c2-containers.mmd`: containers and major runtime relationships.
- `C4/C3/api/c3-central-server-api-refined.mmd`: proposed Laravel components.
- `C4/C3/Admin/c3-admin-review-dashboard.mmd`: Flutter desktop presentation/domain/data/core components.
- `C4/C3/User/c3-mobile-application.mmd`: mobile architecture context; do not implement it during the desktop phase.
- `C4/**/c4_model.json`: machine-readable C4 element and relationship descriptions.
- `PROJECT_PROGRESS.md`: implementation status and phase gates.

When diagrams, supplied SQL, detailed requirements, and confirmed decisions differ, report the mismatch and do not silently choose one. Use the existing XAMPP MariaDB 10.4.32 local instance; no database-server upgrade is planned. Laravel migrations are the source of truth for creating and changing the application schema; MariaDB still parses and enforces the SQL and constraints emitted by those migrations. Preserve `nutrition_platform_schema_v1_9_final.sql` as the supplied MySQL-compatible reference, but adapt unsupported functions rather than executing it unchanged. The two `JSON_SCHEMA_VALID` rules must be enforced by Laravel request/domain validation because MariaDB 10.4.32 does not provide that function; `REGEXP_LIKE` checks also need MariaDB-compatible expressions. The detailed requirements document specifies MySQL 8.0.16 or later (DAT-02); compatibility of its database requirements with the confirmed MariaDB 10.4.32 setup must be reviewed and documented, not assumed. The cloud database version must be confirmed before deployment. Although the requirements document describes mobile and SQLite functionality, the mobile app and its local database remain out of implementation scope; their C4 entries are architectural context only.

Treat `Docs/PROJECT_TREE.md` as the structural blueprint for the Laravel API, implementing the documented module/layer boundaries and architecture-test intent in coherent vertical slices rather than treating its proposed file inventory as already implemented. Its MySQL 8.0.16+ assumption does not override the confirmed MariaDB 10.4.32 decision; validate or adapt database-specific details. Client-only Flutter/mobile items remain outside the server implementation scope.

## 3. Architecture

### Database

- Preserve all supplied domains and referential constraints.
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

Preferred state-management and project tooling should be introduced consistently. Do not establish a new pattern in each feature.

## 4. Core Domain Rules

- `app_users` must have at least email or phone.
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

### Phase Gate Rule

No phase advances until it passes all three gates:

1. implementation gate;
2. focused test gate;
3. integration gate.

Each phase must update `PROJECT_PROGRESS.md` with:

- status;
- implemented scope;
- test evidence;
- integration evidence;
- known risks or blockers;
- next phase.

### Suggested Delivery Order

1. Workspace and toolchain setup.
2. Database migration/seed baseline.
3. Identity and role foundation.
4. Reference data and units.
5. Health profiles and observations.
6. Food, allergen, nutrient, and portion catalogs.
7. Recipe catalogs.
8. Governance, criteria, releases, review, and audit.
9. Nutrition calculation engine and rule evaluator.
10. Plan preparation and tracking.
11. Synchronization contracts.
12. Flutter desktop foundation and integrated feature slices.
13. End-to-end verification and operational documentation.

Do not implement every table at once. Build vertical feature slices with migrations, API endpoints, tests, and dashboard screens where applicable.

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
