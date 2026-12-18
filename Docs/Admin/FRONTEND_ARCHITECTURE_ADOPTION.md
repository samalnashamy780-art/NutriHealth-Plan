# Flutter Administration Architecture Adoption

Status: conditionally adopted for architecture review; implementation not authorized.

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
5. The initial Flutter foundation may proceed only as a separately authorized, wire-independent shell because current staff route files are placeholders and `backend/docs/api/openapi.yaml` does not exist.
6. DTO definitions must remain in `data`; domain entities must stay persistence/API-independent. Mapping failures must produce typed failures rather than crashes.
7. Pure-Dart shared rules and contracts must remain framework-independent.
8. Reconcile enum/value names, bilingual fields, pagination, filters, and error envelopes with canonical SQL, Laravel validation, and approved API contracts.
9. Server rules for permissions, separation of duties, publication, and approval remain authoritative; the client mirrors only presentation-level visibility and validation.
10. No mobile application, local mobile database, offline local database, speculative repository, or speculative endpoint is in scope.

## Implementation gate

The wire-independent Flutter foundation may start only after explicit, separate foundation approval. It must not add API paths, DTOs, request/response models, or feature screens.

Feature/API integration starts only when the following are present:

- an approved API contract for authentication and the selected first slice;
- actual Laravel routes and authorization for that slice;
- agreed JSON naming, pagination, filtering, and error envelopes;
- focused backend tests for that slice.

The likely sequence is:

1. Flutter shell/foundation only.
2. Authentication contract and login slice.
3. One backend/API vertical slice.
4. Matching Flutter integration and contract tests.
5. Further slices one at a time.
