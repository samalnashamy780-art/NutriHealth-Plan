# Flutter Administration Architecture Adoption

Status (2026-12-20): architecture adopted; foundation and reference-data slices implemented, including food-portion management.

This document records the original architecture decision and its gates. The foundation and initial feature gates have since been approved and implemented; current runtime status is maintained in the bilingual project progress files.

The current theme tokens, reusable components, and design rules are documented in the bilingual [Admin UI Design System](./UI_DESIGN_SYSTEM.md) and [مرجع نظام تصميم واجهات الإدارة](./UI_DESIGN_SYSTEM_AR.md).

## Decision

Adopt the supplied feature-first Flutter administration architecture as the target desktop structure, subject to the gates below.

The architecture is suitable because it provides:

- a standalone staff-only administration application;
- Presentation -> Domain -> Data -> Core boundaries;
- feature modules that map to backend staff domains;
- Cubit state holders, GoRouter navigation, and constructor-based dependency injection;
- cross-module contracts instead of direct feature-to-feature imports;
- Arabic/English localization and server-authority assumptions;
- testing locations for widgets, controllers, repositories, and contract drift.

## Required adaptations

1. Treat the 563-file inventory and 150-route count as planning estimates, not an implementation commitment or verified runtime contract.
2. Scaffold P0 foundation and the smallest approved vertical slice only. Do not create the complete P1/P2 file inventory up front.
3. Defer P2/extended modules until their backend contracts and phases are approved.
4. Do not invent endpoint paths, DTO fields, enums, permissions, or error codes. `OpenAPI` must become the authority, with contract tests before feature screens are considered integrated.
5. At the time this decision was recorded, staff route files were placeholders and `backend/docs/api/openapi.yaml` did not exist. The initial Flutter foundation was subsequently approved; authentication and reference-data routes and an OpenAPI contract now exist for the implemented slices.
6. DTO definitions must remain in `data`; domain entities must stay persistence/API-independent. Mapping failures must produce typed failures rather than crashes.
7. Pure-Dart shared rules and contracts must remain framework-independent.
8. Reconcile enum/value names, bilingual fields, pagination, filters, and error envelopes with canonical SQL, Laravel validation, and approved API contracts.
9. Server rules for permissions, separation of duties, publication, and approval remain authoritative; the client mirrors only presentation-level visibility and validation.
10. No mobile application, local mobile database, offline local database, speculative repository, or speculative endpoint is in scope.

## Original implementation gate

The wire-independent Flutter foundation was gated on explicit, separate approval. That approval has since been given, and the foundation was implemented. The original constraint against speculative API paths and models remains applicable to future slices.

Feature/API integration starts only when the following are present:

- an approved API contract for authentication and the selected first slice;
- actual Laravel routes and authorization for that slice;
- agreed JSON naming, pagination, filtering, and error envelopes;
- focused backend tests for that slice.

The original planned sequence was:

1. Flutter shell/foundation only.
2. Authentication contract and login slice.
3. One backend/API vertical slice.
4. Matching Flutter integration and contract tests.
5. Further slices one at a time.

## Status update — 2026-12-19

- Flutter foundation, login/session flow, and measurement-unit, food-group, and dish screens/repositories are implemented.
- Laravel authentication and corresponding reference-data endpoints are implemented; OpenAPI now documents authentication, measurement units, food groups, and dishes.
- Flutter analysis and all 12 current Flutter tests pass. The latest recorded Laravel suite passes 60 tests / 298 assertions.
- Live end-to-end verification is still pending. Recipe management, broader reference catalogs, and other planned modules remain future work.

## Status update — 2026-12-20

- The supplied theme template is adapted to the project's `config/theme` token set and `lib/shared/widgets/admin/` structure. `AdminApp` uses the shared light/dark Material 3 themes; the application shell uses the shared card component.
- Theme tokens cover nutrition-oriented brand colors, surfaces, text, statuses, spacing, radii, and responsive breakpoints. Status badges retain both text and an icon, not color alone. No bundled font was included, so the app keeps platform font fallback.
- Theme and food-item screen tests cover Material 3 configuration, primary-color contrast in both brightness modes, status-badge content, list statuses, and read-only editor controls. The food-item list and editor use the shared design widgets. `flutter analyze` is clean and all 24 Flutter tests pass.
- The adaptation source repository and commit are recorded in `frontend/admin/SOURCES.txt`. Backend layers and API contracts were not changed for this frontend foundation task.

## Status update — 2026-12-20: Food portions

- The food-item editor now loads measurement-unit options and supports listing, creating, updating, and selecting a default food portion through the Laravel API.
- Portion writes are restricted to draft releases and the UI keeps non-draft food items read-only. Focused Flutter tests cover portion mapping, creation, and default selection.
- `flutter analyze` is clean and all 24 Flutter tests pass. Live browser verification passed for sign-in and food-item/portion writes against the isolated test database; verification of other slices remains outstanding.

## Status update — 2026-12-20: UI reference

- Reviewed the user-supplied theme/widget archive and recorded its source repositories and commits in `frontend/admin/SOURCES.txt`.
- Added English and Arabic UI design references covering the existing Material 3 themes, color/spacing/radius tokens, shared widgets, implemented routes, responsive-table/search/filter guidance, accessibility, and localization.
- Retained the platform's existing green palette and components rather than duplicating the archive's color system or copying third-party widget implementations.
