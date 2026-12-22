# Administration Application: Flutter Plan (architecture, file tree and file-by-file table)

This plan defines the staff-facing administration application (data editor, data reviewer, system admin) as a separate Flutter application in the project, matching the administration application in the C4 model. It has no data-collection interface and shares no code or storage with any other application. Its API mapping is based on the proposed Laravel structure in `Docs/PROJECT_TREE.md`: 150 planned staff routes in 9 route files, plus 9 planned shared auth and account routes. These are design-time counts, not implemented or verified runtime routes.

It lists **563 files**: 477 in `lib`, 2 at the project root, 83 in `test`, 1 in `tool`. By priority: P0 317, P1 229, P2 17. Every file appears once in the tree and once in a table. Tree, tables, scaffold script, API coverage and requirement coverage are all generated from one list and checked by script (section 16), so they cannot disagree.

**Priority legend.** P0 = foundation and the content-governance loop (sign-in, reference data, sources and releases, food items). P1 = the remaining base-phase requirements (recipes, criteria, team, dashboard, settings, evaluation, audit view, conveniences). P2 = extended-phase requirements (marked "extended" in the requirements and "(phase 2)" in the API tree): listed so the structure is complete, not built in the MVP.

**Status at the time this plan was drafted.** The C4 reference is `C4/C3/Admin/c3-admin-review-dashboard.mmd`; the Laravel structure is proposed in `Docs/PROJECT_TREE.md`. At that time, the API route files, OpenAPI contract, role configuration, and Flutter application had not yet been implemented. As of 2026-12-19, the project contains Sanctum authentication and reference-data endpoints for measurement units, food groups, and dishes, matching role configuration, an OpenAPI contract for those slices, and a Flutter administration application. The remaining route counts, permissions, and endpoint mappings below are still proposals; do not treat them as implemented coverage or a runtime contract.

1. Standalone project. Create it with `flutter create` before running the scaffold script (the script never overwrites). Everything the application needs is in the tree: entry point, bootstrap, theme, localization, connectivity, secure storage, preferences and file writing. Nothing is assumed to exist already.
2. State holders are Cubits (`flutter_bloc`) in files named `*_controller.dart`; navigation uses `go_router`; dependencies are constructor-injected from one composition root. If another state or router library is chosen, only the controllers, `admin_providers.dart` and `admin_router.dart` change.
3. `backend/docs/api/openapi.yaml` is the planned authority for API paths, verbs, wire names and enum values. The canonical `nutrition_platform_schema_v1_9_final.sql` is available in the repository and is the source for persisted entity fields and constraints; the requirements and backend contract must also be followed. Contract tests, not this plan, pin wire shapes.
4. The application is staff-only and online-only: it needs a session and a connection. It has no offline mode, no local database, no member features and no data-collection features.

## 1. Decisions at a glance

| # | Decision | Why |
|---|---|---|
| 1 | Standalone, staff-only application. Sign-in is the entry point and navigation shows only the modules the role may see. A missing or invalid API address stops the app at start with a configuration error. | Administration is its only function and the Central Server API is its only backend (C4). |
| 2 | Feature-first under `features/admin/<module>`, with 12 modules mapped to the proposed Laravel domains and routes. Modules never import each other. | Most modules map to one route file; auth combines public/account routes and administration is deliberately split into dashboard, system and evaluation. |
| 3 | Each module has `domain`, `application`, `data`, `presentation`. Use cases exist only for real business actions. | Architecture skill: no use case for plain CRUD. |
| 4 | One Dio client behind `ApiConsumer`; endpoint registry mirrors the Laravel route files; no refresh client. | Dio skill, adapted: Sanctum has no refresh token, so renewal is rotation and a 401 ends the session. |
| 5 | Cross-module integration uses contracts in `core/admin/contracts`; pure shared review rules and contracts live in `domain/shared/review`. Owning modules provide implementations, bound in `admin_providers.dart`. | Keeps modules independent (module rule 2, section 3) and preserves the C4 Domain boundary. |
| 6 | The server is the authority for permissions, separation of duties, state transitions and immutability. Client mirrors only hide controls. | AUTH-08, AUTH-09, DAT-04. |
| 7 | Mutations run through `CommandRunner` for connectivity and error handling. Attach/reuse idempotency keys only where the backend contract declares support; poll jobs only through a status resource declared by that contract. | NFR-REL-03, NFR-PER-03. |
| 8 | One review workflow (`ReviewableGateway`, shared use cases, shared sheet) serves releases, recipes and both criterion kinds. | REL-06/07, REC-09/10, STD-07/10 are the same pattern three times. |
| 9 | Published or approved content has no edit affordance. A change creates a new release or version. The audit contract has no write method. | DAT-04, DAT-05, REC-08, REL-09. |
| 10 | No local database and no migrations for the app; nothing sensitive is cached. | Online administration; NFR-SEC-04. |
| 11 | Arabic and English dictionaries. Server-localized names are displayed, stored values never change with display language. Status never relies on colour alone. | NFR-USE-01, NFR-USE-04. |
| 12 | Contract tests (endpoints, enums, error codes against OpenAPI) and an import-rule test make drift a build failure. | NFR-MNT-02; mirrors the proposed API `tests/Architecture`. |

## 2. Application foundation

The application is self-contained. Nothing below is borrowed from another project.

| Area | Where | What it does |
|---|---|---|
| Entry and startup | `lib/main.dart`, `lib/app/bootstrap.dart` | Fixed start order: bindings, `ApiConfig` validation, composition root, dictionaries, display preferences, session restore before the first frame. An invalid API address shows `StartupErrorScreen` and nothing else. |
| Shell and routing | `lib/app` | `AdminApp` builds the router from the module list. The guard sends signed-out users to sign-in and returns them to the same route afterwards. |
| Configuration | `core/api/api_config.dart` | Base URL and environment from `--dart-define`; HTTPS required outside debug. |
| Cross-module calls | `core/admin/contracts`, `domain/shared/review` | Contracts implemented by the owning module and bound in `admin_providers.dart`; shared review rules remain pure Dart. |
| Single source of truth | `core/api/endpoints`, `domain/shared/enums`, `ReviewLifecycle` | API paths, domain values and workflow rules. |
| Theme | `config/theme` | Light and dark themes from one token set. Status is never colour alone. |
| Localization | `config/localization` | `en/ar_admin_strings.dart` plus a parity test. Direction follows the language; stored values never change with the display language. |
| Display preferences | `config/preferences`, `core/platform/preferences_store.dart` | Language and theme mode: the only values kept on the device besides the session token. |
| Connectivity | `core/network/connectivity_checker.dart` | Commands are disabled offline with an explanation; the session banner shows the state. |
| Secrets | `core/platform/secure_storage.dart`, `core/session/session_token_store.dart` | The session token is the only secret held, and it never appears in logs. |
| Files | `core/platform/safe_file_writer.dart` | Downloaded exports only (P2). |
| Screen protection | `core/platform/screen_protection.dart` | Used by `SensitiveContentGuard` where the platform supports it. |
| Schema changes | none | No local tables, so no migrations. |

## 3. Layering and dependency rules

Flow inside a module: `Screen → Controller (Cubit) → Use case (only if needed) → Repository contract → Repository impl → Remote data source → ApiConsumer → Dio interceptors → API`. State flows down, events flow up. Repositories never depend on each other; coordination goes in a use case.

**Module rule 1:** feature modules may use `core`, `shared`, `config` and the pure-Dart `domain/shared` kernel; `core/di` is the composition root and the only place that sees every module. **Module rule 2:** modules never import each other; cross-module integration uses contracts in `core/admin/contracts` and pure shared review contracts in `domain/shared/review`, implemented by owners and bound in `admin_providers.dart`.

| Area | May import | Must not import |
|---|---|---|
| `domain/shared` and `features/admin/<m>/domain` | Dart SDK and pure-Dart domain code under `domain/shared` | `core`, `shared`, `config`, `lib/app`, Flutter, Dio, plugins, application, data, presentation, other modules |
| `…/application` | own `domain`, `domain/shared`, `core/admin`, `core/session`, `core/network` | Dio, widgets, `data` (it uses repository contracts) |
| `…/data` | own `domain`, `domain/shared`, `core/api`, `core/admin`, `core/platform` (`SafeFileWriter`) | `presentation`, other modules |
| `…/presentation` | own `domain` and `application`, `domain/shared`, `core/admin`, `core/session`, `shared` | `data`, Dio, other modules, `lib/app` |
| `core/api` | `core/session/session_ports.dart`, Dart | features, `core/admin` |
| `core/session` | `domain/shared`, `core/platform/secure_storage.dart`, Dart | `core/api` (account validation is injected through a port), features |
| `core/admin` | `domain/shared`, `core/api`, `core/session`, `core/network` (only `module/` may use Flutter) | feature internals, `lib/app` |
| `shared/admin`, `shared/widgets/admin` | `domain/shared`, `core/admin`, `core/session`, `core/platform`, `config` | features |
| `lib/app`, `lib/main.dart` | `core/di`, `config`, `shared`, `core/admin`, `core/session`, `domain/shared`; modules only through `AdminModule` | module internals |
| `core/di/admin_providers.dart` | everything admin (composition root) | n/a |
| `core/platform`, `core/network` | Dart and platform plugins only | `core/admin`, `core/api`, `core/session`, features, `lib/app` |
| `config` | Flutter, `core/platform` | features, `core/admin`, `core/api`, `lib/app` |

Further rules:

1. DTOs never leave `data`. Mapping to entities happens in the repository; a malformed payload becomes a data-format failure, never a crash.
2. Widgets render state and call controller methods. Controllers never hold a `BuildContext`; one-off effects (snackbar, navigation) are listener events, not state.
3. Endpoint paths appear only in `core/api/endpoints`. Data sources replace path parameters through the helper, URL-encoded.
4. Every list is server-paginated and debounced; no full catalogue is ever downloaded.
5. No token, password or health payload in logs, errors or analytics. The redacted logger is debug-only.
6. Every user-visible string is in both dictionaries. Display language never changes stored values.
7. Records in a published, approved or archived state show no edit controls, with an explanation and the path to a correction.

`test/architecture/admin_layering_test.dart` enforces the table above by scanning imports.

`lib/domain/shared` is the pure-Dart shared kernel inside the C4 Domain component. Feature Domain may import it, but it may import no infrastructure or feature code. `core/admin` contains application orchestration, cross-module integration and shell descriptors; it is not a Domain dependency.

## 4. Module map

| Flutter module | Laravel module | Proposed route file | Planned routes | Actors | Requirements | New files |
|---|---|---|---|---|---|---|
| `features/admin/auth` | IdentityAccess | `public.php, account.php (9 used)` | 9 | All staff | AUTH-03 to AUTH-05, AUTH-10, MOB-10 | 21 |
| `features/admin/reference_data` | FoodCatalog (reference) | `reference.php` | 25 | Editor | REF-01 to REF-04, REF-07, REF-08 | 34 |
| `features/admin/medical_content` | MedicalContent (reference) | `medical-content.php` | 16 | Editor | REF-05, REF-06, STD-03 | 26 |
| `features/admin/governance` | ContentGovernance | `governance.php` | 20 | Editor, reviewer, admin | REL-01 to REL-12, AUD-02, AUD-04 | 43 |
| `features/admin/audit` | ContentGovernance | `audit.php` | 3 | Admin | AUD-05, AUD-06 | 17 |
| `features/admin/food_catalog` | FoodCatalog | `food-catalog.php` | 24 | Editor (all staff read) | FOOD-01 to FOOD-11 | 47 |
| `features/admin/recipes` | FoodCatalog (recipes) | `recipes.php` | 24 | Editor, reviewer | REC-01 to REC-11 | 39 |
| `features/admin/standards` | MedicalContent (criteria) | `criteria.php` | 18 | Editor, reviewer | STD-01 to STD-10, STD-15 | 40 |
| `features/admin/team` | IdentityAccess (team) | `team.php` | 7 | Admin | AUTH-06, AUTH-07 | 14 |
| `features/admin/dashboard` | Administration | `administration.php (2)` | 2 | Admin; reviewer for queue | ADM-01, ADM-02 | 15 |
| `features/admin/system` | Administration | `administration.php (5)` | 5 | Admin | ADM-03 to ADM-05 | 23 |
| `features/admin/evaluation` | Administration (evaluation) | `administration.php (6)` | 6 | Reviewer, admin | EVL-01 to EVL-05 | 32 |

Dashboard, system and evaluation split the 13 proposed routes of `administration.php` (2 + 5 + 6). The proposed backend tree assigns `STD-01` (standard reference) to data-source endpoints. Based on that proposed inventory, the app does not use member registration, account closure request or member data export; contact verification and resend are reserved as P2.

All route counts and mappings in this section come from the proposed `Docs/PROJECT_TREE.md` inventory. They must be reconciled against the implemented Laravel routes and OpenAPI contract before endpoint code is written.

## 5. Contracts at a glance

Signatures only; they show how modules cooperate without importing each other. Not compiled.

```dart
// domain/shared/result.dart
sealed class Result<T> { const Result(); }
final class Success<T> extends Result<T> { const Success(this.value); final T value; }
final class Failed<T> extends Result<T> { const Failed(this.failure); final AdminFailure failure; }

// core/api/api_consumer.dart  (no Dio types)
abstract interface class ApiConsumer {
  Future<Object?> get(String path, {Map<String, Object?>? query, ApiCallOptions? options});
  Future<Object?> post(String path, {Object? body, ApiCallOptions? options});
  Future<Object?> put(String path, {Object? body, ApiCallOptions? options});
  Future<Object?> patch(String path, {Object? body, ApiCallOptions? options});
  Future<Object?> delete(String path, {Object? body, ApiCallOptions? options});
  Future<Object?> upload(String path, {required UploadFile file, Map<String, String>? fields, ApiCallOptions? options});
}

// core/admin/contracts/entity_lookup.dart  (implemented by the owning module)
enum LookupKind { measurementUnit, nutrient, foodGroup, allergen, healthCondition, healthIndicator,
  diseaseStage, dataSource, dataRelease, foodItem, dish, recipe, staffAccount }
abstract interface class EntityLookup {
  LookupKind get kind;
  Future<Result<Paged<LookupItem>>> search(LookupQuery query);
  Future<Result<LookupItem?>> byId(String id);
}

// domain/shared/review/reviewable_gateway.dart  (releases, recipes, both criterion kinds)
abstract interface class ReviewableGateway<T> {
  Future<Result<ValidationReport>> validate(String id);
  Future<Result<T>> submitForReview(String id, {String? idempotencyKey});
  Future<Result<T>> recordDecision(String id, ReviewDecisionInput input, {String? idempotencyKey});
}

// core/admin/commands/command_runner.dart
final class CommandRunner {
  CommandRunner({required ConnectivityChecker connectivity});
  Future<Result<T>> run<T>(Future<Result<T>> Function(String? idempotencyKey) command, {CommandIntent? intent});
}

// core/admin/module/admin_module.dart  (the only way the shell learns about a module)
abstract interface class AdminModule {
  String get id;
  String get titleKey;
  IconData get icon;
  int get order;
  Set<Permission> get visibleWith;      // any-of
  List<AdminRouteSpec> get routes;
}

// core/admin/navigation/admin_target.dart  (ids only, so deep links and restoration work)
sealed class AdminTarget { const AdminTarget(); }
final class ReleaseTarget extends AdminTarget { const ReleaseTarget(this.releaseId); final String releaseId; }
// SourceTarget, RecipeTarget, FoodItemTarget, CriterionTarget, AuditEventTarget, ReviewQueueTarget …
```

Registries filled in `admin_providers.dart`: `LookupRegistry` (13 kinds, one owner each), `ReviewQueueProvider` list (governance, recipes, standards), module list (12 entries).

## 6. Request path and failure handling

Interceptor order (fixed in `api_client_factory.dart`, tested): request id, locale, client version, auth, session expiry, redacted log (debug only).

| Server or local signal | `AdminFailure` | Behaviour in the UI |
|---|---|---|
| Not online (checked before sending) | offline | Command disabled with the reason; nothing is sent. |
| Network error, timeout | network, timeout | Retry; reuse the same idempotency key only when the endpoint contract supports it. |
| 401 on an authenticated call | unauthorized | Session expires, banner, sign-in, return to the same route after sign-in. |
| 403 / `EnsureRole` | forbidden | Access-denied view. |
| 422 | validation (field errors) | Inline errors on the fields; message says which constraint failed (NFR-USE-03). |
| `SeparationOfDutiesException` | separation of duties | Explains that the reviewer cannot review their own work (AUTH-09). |
| `InvalidStateTransitionException` | invalid transition | Reload the record and show its current status. |
| `ReleaseNotEditableException`, `ForbidPublishedMutation` | release not editable | Immutability explanation plus "create correction release" (DAT-04, REL-09). |
| `ReleaseNotPublishableException` | release not publishable (findings) | Opens the validation report. |
| `ImportValidationFailedException` | import failed (findings) | Opens the import report. |
| `SourceInUseException` | source in use | Explains that the source is referenced; edit is still allowed (REL-02). |
| `UnitDimensionMismatchException` | unit mismatch | Error on the unit field (REF-01). |
| `MissingPortionConversionException` | missing conversion | Asks for grams (REC-04). |
| `ClientVersionUnsupportedException` | update required | Update-required screen; admin commands blocked (MOB-10). |
| 429 | rate limited | Wait-and-retry hint. |
| 5xx | server | Message plus the request id for support. |
| Malformed body | data format | Message plus request id; nothing is partially shown as valid. |

## 7. Workflows and role gating

Client tables are hints that decide which buttons appear. The server decides what is allowed.

**Release (REL-03 to REL-12)**

| From | Action | Who (requirements) | Condition |
|---|---|---|---|
| draft | import batch, edit, validate | editor | still a draft |
| draft | submit for review | editor (REL-06) | no blocking finding |
| in review | approve, reject or return for edit, with comment | reviewer (REL-07) | not the author (AUTH-09) |
| approved | publish | reviewer (REL-08) | atomic; one idempotency key per intent |
| published | create correction (new draft) | editor (REL-09) | published data is never overwritten |
| published | archive | admin (REL-10) | history kept |
| published | select as operational | admin (REL-12, P2) | reason recorded |
| returned or rejected | back to draft | editor | must match the implemented backend release policy |

**Recipe and criterion (REC lifecycle table, STD-10):** draft → in review (after completeness or validation passes); in review → approved or rejected (reviewer, not the author, with comment); rejected → draft; approved stays approved, only the active flag may change, and a content change creates the next recipe version. A recipe is selectable only when approved and active.

**Who does what, by the actor column of the requirements**

| Capability | Actor |
|---|---|
| Reference data, sources, release drafts and imports, food items, recipes, criteria (create and edit), submit for review | Data editor |
| Review decisions, publish, plan quality review | Data reviewer |
| Compare releases, criterion simulation | Editor and reviewer |
| Archive and operational release, audit log, team accounts, settings, dashboard, backups, evaluation report | System admin |
| Browse and view details | All staff |

`role_permission_matrix_test.dart` checks the proposed matrix against the requirements actor table. `backend/config/roles.php` now exists and defines the implemented permissions for measurement units, food groups, and dishes; reconcile the remaining proposed matrix against that configuration as each feature is implemented. Where requirements are silent, the implemented server policy must win.

## 8. Full file tree

New files only. Existing files that change are listed in section 12.

```text
.
├── lib/
│   ├── app/
│   │   ├── admin_app.dart
│   │   ├── admin_navigation_shell.dart
│   │   ├── admin_navigator_impl.dart
│   │   ├── admin_route_guard.dart
│   │   ├── admin_router.dart
│   │   ├── admin_session_banner.dart
│   │   ├── bootstrap.dart
│   │   └── startup_error_screen.dart
│   ├── config/
│   │   ├── localization/
│   │   │   ├── dictionaries/
│   │   │   │   ├── ar_admin_strings.dart
│   │   │   │   └── en_admin_strings.dart
│   │   │   └── admin_localizations.dart
│   │   ├── preferences/
│   │   │   └── display_preferences_controller.dart
│   │   └── theme/
│   │       ├── admin_theme.dart
│   │       └── admin_tokens.dart
│   ├── core/
│   │   ├── admin/
│   │   │   ├── commands/
│   │   │   │   ├── command_intent.dart
│   │   │   │   ├── command_runner.dart
│   │   │   │   ├── job_poller.dart
│   │   │   │   └── job_snapshot.dart
│   │   │   ├── contracts/
│   │   │   │   ├── entity_lookup.dart
│   │   │   │   ├── lookup_registry.dart
│   │   │   │   └── review_queue_provider.dart
│   │   │   ├── failures/
│   │   │   │   └── failure_mapper.dart
│   │   │   ├── module/
│   │   │   │   ├── admin_module.dart
│   │   │   │   └── admin_route_spec.dart
│   │   │   ├── navigation/
│   │   │   │   ├── admin_home_target.dart
│   │   │   │   ├── admin_navigator.dart
│   │   │   │   └── admin_target.dart
│   │   │   ├── review/
│   │   │   │   └── validation_report_parser.dart
│   │   ├── api/
│   │   │   ├── endpoints/
│   │   │   │   ├── administration_endpoints.dart
│   │   │   │   ├── audit_endpoints.dart
│   │   │   │   ├── auth_endpoints.dart
│   │   │   │   ├── criteria_endpoints.dart
│   │   │   │   ├── endpoints.dart
│   │   │   │   ├── food_catalog_endpoints.dart
│   │   │   │   ├── governance_endpoints.dart
│   │   │   │   ├── medical_content_endpoints.dart
│   │   │   │   ├── recipes_endpoints.dart
│   │   │   │   ├── reference_endpoints.dart
│   │   │   │   └── team_endpoints.dart
│   │   │   ├── interceptors/
│   │   │   │   ├── auth_interceptor.dart
│   │   │   │   ├── client_version_interceptor.dart
│   │   │   │   ├── locale_interceptor.dart
│   │   │   │   ├── redacted_log_interceptor.dart
│   │   │   │   ├── request_id_interceptor.dart
│   │   │   │   └── session_expiry_interceptor.dart
│   │   │   ├── api_call_options.dart
│   │   │   ├── api_client_factory.dart
│   │   │   ├── api_config.dart
│   │   │   ├── api_consumer.dart
│   │   │   ├── api_envelope.dart
│   │   │   ├── api_error_code.dart
│   │   │   ├── api_error_envelope.dart
│   │   │   ├── api_exception.dart
│   │   │   ├── api_headers.dart
│   │   │   ├── dio_consumer.dart
│   │   │   └── idempotency_key_factory.dart
│   │   ├── di/
│   │   │   └── admin_providers.dart
│   │   ├── network/
│   │   │   └── connectivity_checker.dart
│   │   ├── platform/
│   │   │   ├── preferences_store.dart
│   │   │   ├── safe_file_writer.dart
│   │   │   ├── screen_protection.dart
│   │   │   └── secure_storage.dart
│   │   └── session/
│   │       ├── permission.dart
│   │       ├── role_permission_matrix.dart
│   │       ├── session_manager.dart
│   │       ├── session_ports.dart
│   │       ├── session_restorer.dart
│   │       ├── session_token_store.dart
│   │       └── staff_session.dart
│   ├── domain/
│   │   └── shared/
│   │       ├── enums/
│   │       │   ├── account_role.dart
│   │       │   ├── account_status.dart
│   │       │   ├── allergen_presence.dart
│   │       │   ├── export_format.dart
│   │       │   ├── food_state.dart
│   │       │   ├── issue_severity.dart
│   │       │   ├── physiological_state.dart
│   │       │   ├── release_status.dart
│   │       │   ├── review_decision.dart
│   │       │   ├── review_status.dart
│   │       │   ├── sex.dart
│   │       │   └── value_kind.dart
│   │       ├── failures/
│   │       │   └── admin_failure.dart
│   │       ├── pagination/
│   │       │   ├── page_query.dart
│   │       │   └── paged.dart
│   │       ├── review/
│   │       │   ├── record_review_decision.dart
│   │       │   ├── review_decision_input.dart
│   │       │   ├── review_lifecycle.dart
│   │       │   ├── reviewable_gateway.dart
│   │       │   ├── submit_for_review.dart
│   │       │   └── validation_report.dart
│   │       ├── value/
│   │       │   ├── entity_ref.dart
│   │       │   ├── localized_name.dart
│   │       │   ├── provenance.dart
│   │       │   └── resource_abilities.dart
│   │       └── result.dart
│   ├── features/
│   │   └── admin/
│   │       ├── audit/
│   │       │   ├── application/
│   │       │   │   └── audit_export_service.dart
│   │       │   ├── data/
│   │       │   │   ├── audit_event_model.dart
│   │       │   │   ├── audit_remote_data_source.dart
│   │       │   │   └── audit_repository_impl.dart
│   │       │   ├── domain/
│   │       │   │   ├── audit_action.dart
│   │       │   │   ├── audit_entity_type.dart
│   │       │   │   ├── audit_event.dart
│   │       │   │   ├── audit_event_type.dart
│   │       │   │   ├── audit_filter.dart
│   │       │   │   └── audit_repository.dart
│   │       │   └── presentation/
│   │       │       ├── audit_event_detail_sheet.dart
│   │       │       ├── audit_event_tile.dart
│   │       │       ├── audit_export_action.dart
│   │       │       ├── audit_filter_bar.dart
│   │       │       ├── audit_log_controller.dart
│   │       │       ├── audit_log_screen.dart
│   │       │       └── audit_module.dart
│   │       ├── auth/
│   │       │   ├── application/
│   │       │   │   ├── client_compatibility_checker.dart
│   │       │   │   ├── sign_in_staff.dart
│   │       │   │   ├── sign_out_staff.dart
│   │       │   │   └── token_rotation_service.dart
│   │       │   ├── data/
│   │       │   │   ├── auth_remote_data_source.dart
│   │       │   │   ├── auth_repository_impl.dart
│   │       │   │   ├── login_response_model.dart
│   │       │   │   └── staff_account_model.dart
│   │       │   ├── domain/
│   │       │   │   ├── auth_repository.dart
│   │       │   │   ├── client_compatibility.dart
│   │       │   │   └── staff_account.dart
│   │       │   └── presentation/
│   │       │       ├── account_controller.dart
│   │       │       ├── account_screen.dart
│   │       │       ├── auth_module.dart
│   │       │       ├── login_controller.dart
│   │       │       ├── login_screen.dart
│   │       │       ├── password_reset_controller.dart
│   │       │       ├── password_reset_request_screen.dart
│   │       │       ├── password_reset_screen.dart
│   │       │       ├── update_required_screen.dart
│   │       │       └── verify_contact_screen.dart
│   │       ├── dashboard/
│   │       │   ├── application/
│   │       │   │   └── review_queue_aggregator.dart
│   │       │   ├── data/
│   │       │   │   ├── admin_dashboard_model.dart
│   │       │   │   ├── dashboard_remote_data_source.dart
│   │       │   │   ├── dashboard_repository_impl.dart
│   │       │   │   └── data_quality_indicators_model.dart
│   │       │   ├── domain/
│   │       │   │   ├── admin_dashboard.dart
│   │       │   │   ├── dashboard_repository.dart
│   │       │   │   └── data_quality_indicators.dart
│   │       │   └── presentation/
│   │       │       ├── dashboard_controller.dart
│   │       │       ├── dashboard_module.dart
│   │       │       ├── dashboard_screen.dart
│   │       │       ├── metric_tile.dart
│   │       │       ├── quality_indicator_card.dart
│   │       │       ├── review_queue_controller.dart
│   │       │       └── review_queue_screen.dart
│   │       ├── evaluation/
│   │       │   ├── application/
│   │       │   │   ├── quality_review_rubric.dart
│   │       │   │   └── run_evaluation.dart
│   │       │   ├── data/
│   │       │   │   ├── calculation_evaluation_model.dart
│   │       │   │   ├── criteria_evaluation_model.dart
│   │       │   │   ├── evaluation_remote_data_source.dart
│   │       │   │   ├── evaluation_report_model.dart
│   │       │   │   ├── evaluation_repository_impl.dart
│   │       │   │   ├── plan_quality_candidate_model.dart
│   │       │   │   ├── plan_quality_review_model.dart
│   │       │   │   ├── plan_quality_review_repository_impl.dart
│   │       │   │   ├── usability_feedback_model.dart
│   │       │   │   └── usability_feedback_repository_impl.dart
│   │       │   ├── domain/
│   │       │   │   ├── calculation_evaluation_result.dart
│   │       │   │   ├── criteria_evaluation_result.dart
│   │       │   │   ├── evaluation_report.dart
│   │       │   │   ├── evaluation_repository.dart
│   │       │   │   ├── plan_quality_candidate.dart
│   │       │   │   ├── plan_quality_review.dart
│   │       │   │   ├── plan_quality_review_repository.dart
│   │       │   │   ├── usability_feedback.dart
│   │       │   │   └── usability_feedback_repository.dart
│   │       │   └── presentation/
│   │       │       ├── evaluation_case_table.dart
│   │       │       ├── evaluation_controller.dart
│   │       │       ├── evaluation_hub_screen.dart
│   │       │       ├── evaluation_module.dart
│   │       │       ├── evaluation_report_controller.dart
│   │       │       ├── evaluation_report_screen.dart
│   │       │       ├── evaluation_run_card.dart
│   │       │       ├── plan_quality_review_controller.dart
│   │       │       ├── plan_quality_review_form.dart
│   │       │       ├── plan_quality_review_screen.dart
│   │       │       └── usability_feedback_screen.dart
│   │       ├── food_catalog/
│   │       │   ├── application/
│   │       │   │   ├── completeness_summarizer.dart
│   │       │   │   ├── food_form_rules.dart
│   │       │   │   ├── load_food_item_detail.dart
│   │       │   │   └── provenance_policy.dart
│   │       │   ├── data/
│   │       │   │   ├── completeness_issue_model.dart
│   │       │   │   ├── duplicate_candidate_model.dart
│   │       │   │   ├── food_allergen_link_model.dart
│   │       │   │   ├── food_allergen_repository_impl.dart
│   │       │   │   ├── food_catalog_lookups.dart
│   │       │   │   ├── food_catalog_remote_data_source.dart
│   │       │   │   ├── food_item_model.dart
│   │       │   │   ├── food_item_repository_impl.dart
│   │       │   │   ├── food_nutrient_value_model.dart
│   │       │   │   ├── food_nutrient_value_repository_impl.dart
│   │       │   │   ├── food_portion_model.dart
│   │       │   │   └── food_portion_repository_impl.dart
│   │       │   ├── domain/
│   │       │   │   ├── completeness_gap.dart
│   │       │   │   ├── completeness_issue.dart
│   │       │   │   ├── duplicate_candidate.dart
│   │       │   │   ├── food_allergen_link.dart
│   │       │   │   ├── food_allergen_repository.dart
│   │       │   │   ├── food_item.dart
│   │       │   │   ├── food_item_detail.dart
│   │       │   │   ├── food_item_repository.dart
│   │       │   │   ├── food_nutrient_value.dart
│   │       │   │   ├── food_nutrient_value_repository.dart
│   │       │   │   ├── food_portion.dart
│   │       │   │   ├── food_portion_repository.dart
│   │       │   │   └── nutrient_value_status.dart
│   │       │   └── presentation/
│   │       │       ├── completeness_controller.dart
│   │       │       ├── completeness_screen.dart
│   │       │       ├── duplicates_controller.dart
│   │       │       ├── duplicates_screen.dart
│   │       │       ├── food_allergen_form_sheet.dart
│   │       │       ├── food_allergens_controller.dart
│   │       │       ├── food_allergens_panel.dart
│   │       │       ├── food_catalog_module.dart
│   │       │       ├── food_item_detail_controller.dart
│   │       │       ├── food_item_detail_screen.dart
│   │       │       ├── food_item_form_sheet.dart
│   │       │       ├── food_items_screen.dart
│   │       │       ├── food_nutrient_values_controller.dart
│   │       │       ├── food_portions_controller.dart
│   │       │       ├── nutrient_value_form_sheet.dart
│   │       │       ├── nutrient_values_panel.dart
│   │       │       ├── portion_form_sheet.dart
│   │       │       └── portions_panel.dart
│   │       ├── governance/
│   │       │   ├── application/
│   │       │   │   ├── compare_releases.dart
│   │       │   │   ├── import_release_batch.dart
│   │       │   │   ├── publish_release.dart
│   │       │   │   ├── release_issue_grouping.dart
│   │       │   │   └── release_lifecycle.dart
│   │       │   ├── data/
│   │       │   │   ├── data_release_model.dart
│   │       │   │   ├── data_release_repository_impl.dart
│   │       │   │   ├── data_source_model.dart
│   │       │   │   ├── data_source_repository_impl.dart
│   │       │   │   ├── governance_lookups.dart
│   │       │   │   ├── governance_remote_data_source.dart
│   │       │   │   ├── governance_review_queue_provider.dart
│   │       │   │   ├── release_comparison_model.dart
│   │       │   │   ├── release_import_model.dart
│   │       │   │   ├── release_import_repository_impl.dart
│   │       │   │   ├── release_inspection_model.dart
│   │       │   │   └── release_workflow_repository_impl.dart
│   │       │   ├── domain/
│   │       │   │   ├── data_release.dart
│   │       │   │   ├── data_release_repository.dart
│   │       │   │   ├── data_source.dart
│   │       │   │   ├── data_source_repository.dart
│   │       │   │   ├── import_status.dart
│   │       │   │   ├── publisher_type.dart
│   │       │   │   ├── release_comparison.dart
│   │       │   │   ├── release_import.dart
│   │       │   │   ├── release_import_repository.dart
│   │       │   │   ├── release_inspection.dart
│   │       │   │   ├── release_workflow_repository.dart
│   │       │   │   └── source_type.dart
│   │       │   └── presentation/
│   │       │       ├── data_source_form_sheet.dart
│   │       │       ├── data_sources_screen.dart
│   │       │       ├── governance_module.dart
│   │       │       ├── operational_release_dialog.dart
│   │       │       ├── release_action_bar.dart
│   │       │       ├── release_comparison_controller.dart
│   │       │       ├── release_comparison_screen.dart
│   │       │       ├── release_detail_controller.dart
│   │       │       ├── release_detail_screen.dart
│   │       │       ├── release_form_sheet.dart
│   │       │       ├── release_import_controller.dart
│   │       │       ├── release_import_panel.dart
│   │       │       ├── release_inspection_view.dart
│   │       │       └── releases_screen.dart
│   │       ├── medical_content/
│   │       │   ├── application/
│   │       │   │   └── medical_form_rules.dart
│   │       │   ├── data/
│   │       │   │   ├── disease_stage_model.dart
│   │       │   │   ├── disease_stage_repository_impl.dart
│   │       │   │   ├── health_condition_model.dart
│   │       │   │   ├── health_condition_repository_impl.dart
│   │       │   │   ├── health_indicator_model.dart
│   │       │   │   ├── health_indicator_repository_impl.dart
│   │       │   │   ├── medical_content_lookups.dart
│   │       │   │   └── medical_content_remote_data_source.dart
│   │       │   ├── domain/
│   │       │   │   ├── condition_category.dart
│   │       │   │   ├── disease_stage.dart
│   │       │   │   ├── disease_stage_repository.dart
│   │       │   │   ├── health_condition.dart
│   │       │   │   ├── health_condition_repository.dart
│   │       │   │   ├── health_indicator.dart
│   │       │   │   ├── health_indicator_repository.dart
│   │       │   │   └── indicator_type.dart
│   │       │   └── presentation/
│   │       │       ├── condition_detail_controller.dart
│   │       │       ├── condition_detail_screen.dart
│   │       │       ├── condition_form_sheet.dart
│   │       │       ├── conditions_tab.dart
│   │       │       ├── indicator_form_sheet.dart
│   │       │       ├── indicators_tab.dart
│   │       │       ├── medical_content_hub_screen.dart
│   │       │       ├── medical_content_module.dart
│   │       │       └── stage_form_sheet.dart
│   │       ├── recipes/
│   │       │   ├── application/
│   │       │   │   ├── recipe_editor_rules.dart
│   │       │   │   └── recipe_version_policy.dart
│   │       │   ├── data/
│   │       │   │   ├── dish_model.dart
│   │       │   │   ├── dish_repository_impl.dart
│   │       │   │   ├── recipe_allergen_summary_model.dart
│   │       │   │   ├── recipe_analysis_repository_impl.dart
│   │       │   │   ├── recipe_ingredient_model.dart
│   │       │   │   ├── recipe_ingredient_repository_impl.dart
│   │       │   │   ├── recipe_model.dart
│   │       │   │   ├── recipe_nutrition_model.dart
│   │       │   │   ├── recipe_repository_impl.dart
│   │       │   │   ├── recipe_workflow_repository_impl.dart
│   │       │   │   ├── recipes_lookups.dart
│   │       │   │   ├── recipes_remote_data_source.dart
│   │       │   │   └── recipes_review_queue_provider.dart
│   │       │   ├── domain/
│   │       │   │   ├── dish.dart
│   │       │   │   ├── dish_repository.dart
│   │       │   │   ├── recipe.dart
│   │       │   │   ├── recipe_allergen_summary.dart
│   │       │   │   ├── recipe_analysis_repository.dart
│   │       │   │   ├── recipe_ingredient.dart
│   │       │   │   ├── recipe_ingredient_repository.dart
│   │       │   │   ├── recipe_nutrition.dart
│   │       │   │   ├── recipe_repository.dart
│   │       │   │   └── recipe_workflow_repository.dart
│   │       │   └── presentation/
│   │       │       ├── dish_form_sheet.dart
│   │       │       ├── dishes_screen.dart
│   │       │       ├── recipe_allergens_view.dart
│   │       │       ├── recipe_analysis_controller.dart
│   │       │       ├── recipe_detail_controller.dart
│   │       │       ├── recipe_detail_screen.dart
│   │       │       ├── recipe_form_sheet.dart
│   │       │       ├── recipe_ingredient_form_sheet.dart
│   │       │       ├── recipe_ingredients_controller.dart
│   │       │       ├── recipe_ingredients_panel.dart
│   │       │       ├── recipe_nutrition_view.dart
│   │       │       ├── recipe_version_banner.dart
│   │       │       ├── recipes_module.dart
│   │       │       └── recipes_screen.dart
│   │       ├── reference_data/
│   │       │   ├── application/
│   │       │   │   ├── food_group_tree_builder.dart
│   │       │   │   └── reference_data_form_rules.dart
│   │       │   ├── data/
│   │       │   │   ├── allergen_model.dart
│   │       │   │   ├── allergen_repository_impl.dart
│   │       │   │   ├── food_group_model.dart
│   │       │   │   ├── food_group_repository_impl.dart
│   │       │   │   ├── measurement_unit_model.dart
│   │       │   │   ├── measurement_unit_repository_impl.dart
│   │       │   │   ├── nutrient_model.dart
│   │       │   │   ├── nutrient_repository_impl.dart
│   │       │   │   ├── reference_data_lookups.dart
│   │       │   │   └── reference_data_remote_data_source.dart
│   │       │   ├── domain/
│   │       │   │   ├── allergen.dart
│   │       │   │   ├── allergen_repository.dart
│   │       │   │   ├── food_group.dart
│   │       │   │   ├── food_group_repository.dart
│   │       │   │   ├── measurement_unit.dart
│   │       │   │   ├── measurement_unit_repository.dart
│   │       │   │   ├── nutrient.dart
│   │       │   │   ├── nutrient_group.dart
│   │       │   │   ├── nutrient_repository.dart
│   │       │   │   └── unit_dimension.dart
│   │       │   └── presentation/
│   │       │       ├── allergen_form_sheet.dart
│   │       │       ├── allergens_tab.dart
│   │       │       ├── food_group_form_sheet.dart
│   │       │       ├── food_group_move_sheet.dart
│   │       │       ├── food_group_tree_controller.dart
│   │       │       ├── food_groups_tab.dart
│   │       │       ├── nutrient_form_sheet.dart
│   │       │       ├── nutrients_tab.dart
│   │       │       ├── reference_data_hub_screen.dart
│   │       │       ├── reference_data_module.dart
│   │       │       ├── unit_form_sheet.dart
│   │       │       └── units_tab.dart
│   │       ├── standards/
│   │       │   ├── application/
│   │       │   │   ├── applicability_rules.dart
│   │       │   │   ├── criterion_form_rules.dart
│   │       │   │   └── simulation_profile_presets.dart
│   │       │   ├── data/
│   │       │   │   ├── applicability_conditions_model.dart
│   │       │   │   ├── criteria_remote_data_source.dart
│   │       │   │   ├── criterion_simulation_model.dart
│   │       │   │   ├── indicator_criterion_model.dart
│   │       │   │   ├── indicator_criterion_repository_impl.dart
│   │       │   │   ├── nutrient_criterion_model.dart
│   │       │   │   ├── nutrient_criterion_repository_impl.dart
│   │       │   │   └── standards_review_queue_provider.dart
│   │       │   ├── domain/
│   │       │   │   ├── applicability_conditions.dart
│   │       │   │   ├── applicability_scope.dart
│   │       │   │   ├── conditions_match.dart
│   │       │   │   ├── criterion.dart
│   │       │   │   ├── criterion_repository.dart
│   │       │   │   ├── criterion_simulation_result.dart
│   │       │   │   ├── criterion_values.dart
│   │       │   │   ├── evidence_grade.dart
│   │       │   │   ├── indicator_criterion.dart
│   │       │   │   ├── indicator_purpose.dart
│   │       │   │   ├── intake_reference_type.dart
│   │       │   │   ├── nutrient_criterion.dart
│   │       │   │   ├── relationship_type.dart
│   │       │   │   ├── truth_value.dart
│   │       │   │   └── value_basis.dart
│   │       │   └── presentation/
│   │       │       ├── applicability_conditions_editor.dart
│   │       │       ├── applicability_scope_editor.dart
│   │       │       ├── criteria_screen.dart
│   │       │       ├── criterion_detail_controller.dart
│   │       │       ├── criterion_form_controller.dart
│   │       │       ├── criterion_simulation_controller.dart
│   │       │       ├── criterion_simulation_panel.dart
│   │       │       ├── criterion_text_sections_editor.dart
│   │       │       ├── criterion_values_editor.dart
│   │       │       ├── indicator_criterion_detail_screen.dart
│   │       │       ├── indicator_criterion_form_screen.dart
│   │       │       ├── nutrient_criterion_detail_screen.dart
│   │       │       ├── nutrient_criterion_form_screen.dart
│   │       │       └── standards_module.dart
│   │       ├── system/
│   │       │   ├── application/
│   │       │   │   ├── request_backup.dart
│   │       │   │   └── setting_value_codec.dart
│   │       │   ├── data/
│   │       │   │   ├── backup_repository_impl.dart
│   │       │   │   ├── backup_run_model.dart
│   │       │   │   ├── reference_export_repository_impl.dart
│   │       │   │   ├── system_remote_data_source.dart
│   │       │   │   ├── system_setting_model.dart
│   │       │   │   └── system_settings_repository_impl.dart
│   │       │   ├── domain/
│   │       │   │   ├── backup_repository.dart
│   │       │   │   ├── backup_run.dart
│   │       │   │   ├── backup_status.dart
│   │       │   │   ├── reference_export_repository.dart
│   │       │   │   ├── setting_key.dart
│   │       │   │   ├── system_setting.dart
│   │       │   │   └── system_settings_repository.dart
│   │       │   └── presentation/
│   │       │       ├── backups_controller.dart
│   │       │       ├── backups_screen.dart
│   │       │       ├── reference_export_controller.dart
│   │       │       ├── reference_export_sheet.dart
│   │       │       ├── setting_editor_tile.dart
│   │       │       ├── system_module.dart
│   │       │       ├── system_settings_controller.dart
│   │       │       └── system_settings_screen.dart
│   │       └── team/
│   │           ├── application/
│   │           │   └── team_account_rules.dart
│   │           ├── data/
│   │           │   ├── team_account_model.dart
│   │           │   ├── team_lookups.dart
│   │           │   ├── team_remote_data_source.dart
│   │           │   └── team_repository_impl.dart
│   │           ├── domain/
│   │           │   ├── team_account.dart
│   │           │   └── team_repository.dart
│   │           └── presentation/
│   │               ├── account_lifecycle_actions.dart
│   │               ├── role_assignment_sheet.dart
│   │               ├── team_account_controller.dart
│   │               ├── team_account_detail_screen.dart
│   │               ├── team_account_form_sheet.dart
│   │               ├── team_module.dart
│   │               └── team_screen.dart
│   ├── shared/
│   │   ├── admin/
│   │   │   ├── state/
│   │   │   │   ├── detail_cubit.dart
│   │   │   │   ├── entity_form_cubit.dart
│   │   │   │   ├── paged_list_cubit.dart
│   │   │   │   ├── server_field_errors.dart
│   │   │   │   └── unsaved_changes_guard.dart
│   │   │   └── failure_message_resolver.dart
│   │   └── widgets/
│   │       └── admin/
│   │           ├── access_denied_view.dart
│   │           ├── active_toggle_tile.dart
│   │           ├── adaptive_master_detail.dart
│   │           ├── admin_page.dart
│   │           ├── async_state_view.dart
│   │           ├── bilingual_name_field.dart
│   │           ├── confirm_dialog.dart
│   │           ├── display_preferences_menu.dart
│   │           ├── download_result_tile.dart
│   │           ├── entity_picker_field.dart
│   │           ├── failure_view.dart
│   │           ├── form_section_card.dart
│   │           ├── job_progress_card.dart
│   │           ├── paged_list_view.dart
│   │           ├── permission_gate.dart
│   │           ├── provenance_chip.dart
│   │           ├── record_diff_view.dart
│   │           ├── review_decision_sheet.dart
│   │           ├── review_lifecycle_stepper.dart
│   │           ├── search_filter_bar.dart
│   │           ├── sensitive_content_guard.dart
│   │           ├── status_badge.dart
│   │           ├── validation_report_view.dart
│   │           └── value_quality_marker.dart
│   └── main.dart
├── test/
│   ├── app/
│   │   ├── admin_app_test.dart
│   │   ├── admin_route_guard_test.dart
│   │   └── bootstrap_test.dart
│   ├── architecture/
│   │   └── admin_layering_test.dart
│   ├── config/
│   │   ├── display_preferences_controller_test.dart
│   │   └── localization_parity_test.dart
│   ├── contract/
│   │   ├── api_enum_parity_test.dart
│   │   ├── api_error_code_parity_test.dart
│   │   └── staff_endpoints_contract_test.dart
│   ├── core/
│   │   ├── admin/
│   │   │   ├── admin_target_test.dart
│   │   │   ├── command_intent_test.dart
│   │   │   ├── command_runner_test.dart
│   │   │   ├── failure_mapper_test.dart
│   │   │   ├── job_poller_test.dart
│   │   │   └── lookup_registry_test.dart
│   │   ├── api/
│   │   │   ├── api_envelope_test.dart
│   │   │   ├── api_error_envelope_test.dart
│   │   │   ├── auth_interceptor_test.dart
│   │   │   ├── dio_consumer_test.dart
│   │   │   ├── interceptor_order_test.dart
│   │   │   └── session_expiry_interceptor_test.dart
│   │   ├── platform/
│   │   │   └── safe_file_writer_test.dart
│   │   └── session/
│   │       ├── role_permission_matrix_test.dart
│   │       ├── session_manager_test.dart
│   │       ├── session_restorer_test.dart
│   │       └── session_token_store_test.dart
│   ├── domain/
│   │   └── shared/
│   │       ├── localized_name_test.dart
│   │       ├── record_review_decision_test.dart
│   │       ├── review_lifecycle_test.dart
│   │       └── submit_for_review_test.dart
│   ├── features/
│   │   └── admin/
│   │       ├── audit/
│   │       │   ├── audit_log_screen_test.dart
│   │       │   └── audit_repository_test.dart
│   │       ├── auth/
│   │       │   ├── auth_remote_data_source_test.dart
│   │       │   ├── client_compatibility_checker_test.dart
│   │       │   ├── login_controller_test.dart
│   │       │   └── sign_in_staff_test.dart
│   │       ├── dashboard/
│   │       │   ├── dashboard_controller_test.dart
│   │       │   └── review_queue_aggregator_test.dart
│   │       ├── evaluation/
│   │       │   ├── quality_review_rubric_test.dart
│   │       │   └── run_evaluation_test.dart
│   │       ├── food_catalog/
│   │       │   ├── completeness_summarizer_test.dart
│   │       │   ├── food_catalog_remote_data_source_test.dart
│   │       │   ├── food_form_rules_test.dart
│   │       │   ├── food_item_detail_screen_test.dart
│   │       │   ├── load_food_item_detail_test.dart
│   │       │   └── provenance_policy_test.dart
│   │       ├── governance/
│   │       │   ├── compare_releases_test.dart
│   │       │   ├── governance_remote_data_source_test.dart
│   │       │   ├── import_release_batch_test.dart
│   │       │   ├── publish_release_test.dart
│   │       │   ├── release_detail_screen_test.dart
│   │       │   ├── release_issue_grouping_test.dart
│   │       │   └── release_lifecycle_test.dart
│   │       ├── medical_content/
│   │       │   ├── medical_content_remote_data_source_test.dart
│   │       │   └── medical_form_rules_test.dart
│   │       ├── recipes/
│   │       │   ├── recipe_detail_screen_test.dart
│   │       │   ├── recipe_editor_rules_test.dart
│   │       │   ├── recipe_version_policy_test.dart
│   │       │   └── recipes_remote_data_source_test.dart
│   │       ├── reference_data/
│   │       │   ├── food_group_tree_builder_test.dart
│   │       │   ├── reference_data_form_rules_test.dart
│   │       │   ├── reference_data_hub_screen_test.dart
│   │       │   └── reference_data_remote_data_source_test.dart
│   │       ├── standards/
│   │       │   ├── applicability_rules_test.dart
│   │       │   ├── criteria_remote_data_source_test.dart
│   │       │   ├── criterion_form_controller_test.dart
│   │       │   ├── criterion_form_rules_test.dart
│   │       │   └── criterion_simulation_panel_test.dart
│   │       ├── system/
│   │       │   ├── request_backup_test.dart
│   │       │   └── setting_value_codec_test.dart
│   │       └── team/
│   │           ├── team_account_rules_test.dart
│   │           └── team_remote_data_source_test.dart
│   ├── fixtures/
│   │   └── openapi.yaml
│   ├── shared/
│   │   └── admin/
│   │       ├── bilingual_name_field_test.dart
│   │       ├── entity_form_cubit_test.dart
│   │       ├── paged_list_cubit_test.dart
│   │       ├── permission_gate_test.dart
│   │       ├── review_decision_sheet_test.dart
│   │       └── server_field_errors_test.dart
│   └── support/
│       ├── admin_fixtures.dart
│       ├── fake_api_consumer.dart
│       ├── fake_connectivity.dart
│       └── fake_session_manager.dart
├── tool/
│   └── sync_openapi.sh
├── analysis_options.yaml
└── pubspec.yaml
```

## 9. Files and functions

### A. Central Server API transport (core/api)

One configured Dio client for the Laravel Central Server API, hidden behind an `ApiConsumer` contract. Endpoint paths live only here, grouped by the proposed Laravel route files; auth intentionally combines `public.php` and `account.php` in one client file. Contract tests use the copy of `backend/docs/api/openapi.yaml`.

*28 files (P0 27, P1 1, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/core/api/api_consumer.dart` | Transport contract (get, post, put, patch, delete, multipart upload) used by every remote data source. Returns decoded JSON; exposes no Dio types. | NFR-MNT-02 | P0 |
| 2 | `lib/core/api/api_call_options.dart` | Per-call options: idempotency key, timeout override, upload/download progress callback, cancel handle. Plain Dart. | NFR-REL-03, NFR-PER-03 | P0 |
| 3 | `lib/core/api/dio_consumer.dart` | Dio implementation of the contract. Executes requests and translates every `DioException` into an `ApiException` at this boundary; no parsing, no policy. | NFR-SEC-05 | P0 |
| 4 | `lib/core/api/api_client_factory.dart` | Builds the single Dio instance (base options, timeouts, JSON) and fixes the interceptor order. No refresh client: Sanctum has no refresh token, so renewal is rotation (auth module) and a 401 ends the session. | AUTH-10 | P0 |
| 5 | `lib/core/api/api_config.dart` | Base URL and environment from `--dart-define`; HTTPS required outside debug; `validate()` returns the configuration error that bootstrap shows as the startup error screen. | NFR-SEC-01, NFR-MNT-04 | P0 |
| 6 | `lib/core/api/api_headers.dart` | Header names in one place: request id, accept-language, client version/platform, idempotency key. Values verified against OpenAPI. | NFR-MNT-05, MOB-10, NFR-REL-03 | P0 |
| 7 | `lib/core/api/api_exception.dart` | Transport exceptions: network, timeout, cancelled, http (status plus parsed envelope), malformed response. | NFR-USE-03 | P0 |
| 8 | `lib/core/api/api_error_envelope.dart` | Parses the server error envelope: error code, localized message, field errors, request id. | NFR-USE-03, NFR-SEC-05 | P0 |
| 9 | `lib/core/api/api_error_code.dart` | Stable error codes to reconcile with the backend `ErrorCode` catalogue; parity checked against OpenAPI once implemented. | NFR-USE-03 | P0 |
| 10 | `lib/core/api/api_envelope.dart` | Success-envelope helpers: unwrap `data`, parse page meta and links; defensive about malformed roots. | NFR-PER-02 | P0 |
| 11 | `lib/core/api/idempotency_key_factory.dart` | Creates a UUID v4 per user intent for endpoints that declare idempotency support; supported retries reuse that key. | NFR-REL-03 | P0 |
| 12 | `lib/core/api/interceptors/request_id_interceptor.dart` | Adds a request id to every call; the id is shown with server errors so support can correlate logs. | NFR-MNT-05 | P0 |
| 13 | `lib/core/api/interceptors/locale_interceptor.dart` | Sends the display language read from an injected reader (bound to `DisplayPreferencesController`). Stored values are never changed by it. | NFR-USE-01 | P0 |
| 14 | `lib/core/api/interceptors/client_version_interceptor.dart` | Sends app version and platform so the server can refuse an unsupported client. | MOB-10 | P0 |
| 15 | `lib/core/api/interceptors/auth_interceptor.dart` | Adds the bearer token from `SessionTokenReader`; skips the public path set (login, password reset, version). | AUTH-03, AUTH-10 | P0 |
| 16 | `lib/core/api/interceptors/session_expiry_interceptor.dart` | On a 401 from an authenticated call, notifies `SessionExpiryListener` once and passes the error on. Never retries, never refreshes. | AUTH-10, NFR-SEC-05 | P0 |
| 17 | `lib/core/api/interceptors/redacted_log_interceptor.dart` | Debug-only logger that redacts tokens, passwords and bodies; absent from release builds. | NFR-SEC-05, NFR-MNT-05 | P1 |
| 18 | `lib/core/api/endpoints/endpoints.dart` | Shared prefixes (`/api/v1`, `/staff`), URL-encoding path-parameter helper and the public path set. | NFR-MNT-02 | P0 |
| 19 | `lib/core/api/endpoints/auth_endpoints.dart` | Routes from `public.php` and `account.php` that the app uses: login, logout, password reset, password change, account, token rotation, version. | AUTH-03, AUTH-04, AUTH-05, AUTH-10, MOB-10 | P0 |
| 20 | `lib/core/api/endpoints/administration_endpoints.dart` | Mirror of `staff/administration.php` (13 routes). | ADM-01 to ADM-05, EVL-01 to EVL-05 | P0 |
| 21 | `lib/core/api/endpoints/audit_endpoints.dart` | Mirror of `staff/audit.php` (3 routes). | AUD-05, AUD-06 | P0 |
| 22 | `lib/core/api/endpoints/criteria_endpoints.dart` | Mirror of `staff/criteria.php` (18 routes). | STD-02 to STD-10, STD-15 | P0 |
| 23 | `lib/core/api/endpoints/food_catalog_endpoints.dart` | Mirror of `staff/food-catalog.php` (24 routes). | FOOD-01 to FOOD-09 | P0 |
| 24 | `lib/core/api/endpoints/governance_endpoints.dart` | Mirror of `staff/governance.php` (20 routes). | REL-01 to REL-12 | P0 |
| 25 | `lib/core/api/endpoints/medical_content_endpoints.dart` | Mirror of `staff/medical-content.php` (16 routes). | REF-05, REF-06, STD-03 | P0 |
| 26 | `lib/core/api/endpoints/recipes_endpoints.dart` | Mirror of `staff/recipes.php` (24 routes). | REC-01 to REC-10 | P0 |
| 27 | `lib/core/api/endpoints/reference_endpoints.dart` | Mirror of `staff/reference.php` (25 routes). | REF-01 to REF-04 | P0 |
| 28 | `lib/core/api/endpoints/team_endpoints.dart` | Mirror of `staff/team.php` (7 routes). | AUTH-06, AUTH-07 | P0 |

### B. Session and identity (core/session)

Who is signed in, with which role and permissions. `core/api` sees only two narrow ports from here, so the transport never depends on session internals. The token lives in platform secure storage, reached only through `core/platform/secure_storage.dart`.

*7 files (P0 7, P1 0, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/core/session/permission.dart` | Permission catalogue to reconcile with the backend `Permission` enum once implemented (opaque string wrapper plus known constants). Used only to show or hide controls. | AUTH-08 | P0 |
| 2 | `lib/core/session/role_permission_matrix.dart` | Temporary UI-only mirror of the requirements actor table; reconcile with `backend/config/roles.php` and account permissions once those backend contracts exist. Never authority. | AUTH-08 | P0 |
| 3 | `lib/core/session/staff_session.dart` | Immutable session value: account id, display name, domain role, permissions, issued-at and expiry. Never contains the token string. | AUTH-03, AUTH-10 | P0 |
| 4 | `lib/core/session/session_token_store.dart` | Token storage over `SecureStorage`; write, replace and delete only; never displayed or logged. | AUTH-10, NFR-SEC-05 | P0 |
| 5 | `lib/core/session/session_ports.dart` | `SessionTokenReader` and `SessionExpiryListener`, the only session types `core/api` may import. | AUTH-10 | P0 |
| 6 | `lib/core/session/session_manager.dart` | Single source of session state (signedOut, restoring, active, unverified, expired) with a stream for the router and banners; establish, clear, expire. | AUTH-03, AUTH-10 | P0 |
| 7 | `lib/core/session/session_restorer.dart` | Cold start: reads the token, validates it through the account endpoint, refreshes role and permissions. Offline start yields `unverified` (read-only). | AUTH-10, NFR-REL-02 | P0 |

### C. Shared domain kernel and admin core

The pure-Dart models, values, repository contracts and shared review rules below belong to the C4 Domain component. `core/admin` contains application orchestration, cross-module integration and shell descriptors; it may depend on the domain kernel, but Domain never depends on `core/admin`.

#### Shared domain kernel (`lib/domain/shared`)

*26 files (P0 24, P1 1, P2 1)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/domain/shared/enums/account_role.dart` | Domain roles mapped from exact backend values after OpenAPI confirmation; no nutritionist role. | AUTH-06, AUTH-12 | P0 |
| 2 | `lib/domain/shared/enums/account_status.dart` | Account lifecycle values: pending, active, suspended, closed. | AUTH-02, AUTH-07 | P0 |
| 3 | `lib/domain/shared/enums/allergen_presence.dart` | contains, may contain, derived from. There is no negative case; absence means unknown. | FOOD-07, REC-07 | P0 |
| 4 | `lib/domain/shared/enums/export_format.dart` | Export formats offered for audit and reference data export. | AUD-06, ADM-05 | P2 |
| 5 | `lib/domain/shared/enums/food_state.dart` | raw, cooked, dried, frozen, canned, other. | FOOD-04, REC-03 | P0 |
| 6 | `lib/domain/shared/enums/issue_severity.dart` | error (blocking) and warning. | REL-05 | P0 |
| 7 | `lib/domain/shared/enums/physiological_state.dart` | Life-stage values used by criterion applicability. | STD-05 | P0 |
| 8 | `lib/domain/shared/enums/release_status.dart` | draft, in review, approved, published, rejected, archived. | REL-03 to REL-10 | P0 |
| 9 | `lib/domain/shared/enums/review_decision.dart` | approve, reject, return for edit. | REL-07, AUD-03 | P0 |
| 10 | `lib/domain/shared/enums/review_status.dart` | Approval status for recipes and criteria: draft, in review, approved, rejected. | REC-10, STD-10 | P0 |
| 11 | `lib/domain/shared/enums/sex.dart` | Sex values used by criterion applicability. | STD-05 | P0 |
| 12 | `lib/domain/shared/enums/value_kind.dart` | Value kind of a health indicator (number, range, category). | REF-06, STD-04 | P0 |
| 13 | `lib/domain/shared/failures/admin_failure.dart` | Sealed failures: offline, network, timeout, unauthorized, forbidden, not found, validation (field errors), invalid transition, separation of duties, release not editable, release not publishable, source in use, unit mismatch, missing conversion, import failed, update required, conflict, rate limited, server, data format. | NFR-USE-03, AUTH-09, DAT-04 | P0 |
| 14 | `lib/domain/shared/pagination/page_query.dart` | Page, size, search text, sort and typed filters. | NFR-PER-02, FOOD-10 | P0 |
| 15 | `lib/domain/shared/pagination/paged.dart` | `Paged<T>` with page info; every list is server-paginated. | NFR-PER-02 | P0 |
| 16 | `lib/domain/shared/review/record_review_decision.dart` | Shared use case: enforce the comment rule, record the decision and surface separation-of-duties refusals. | REL-07, AUD-03, AUTH-09 | P0 |
| 17 | `lib/domain/shared/review/review_decision_input.dart` | Decision (approve, reject, return for edit) plus comment; a comment is mandatory for reject and return. | REL-07, AUD-03, REC-10 | P0 |
| 18 | `lib/domain/shared/review/review_lifecycle.dart` | Pure table of allowed actions for draft, in review, approved, rejected, by role and author hint. Mirrors the requirement tables; the server decides. | REC-10, STD-10, AUTH-09 | P0 |
| 19 | `lib/domain/shared/review/reviewable_gateway.dart` | Pure repository contract for validation, submission and review decisions; implemented by owning feature data layers. | REL-06, REL-07, REC-09, REC-10, STD-10 | P0 |
| 20 | `lib/domain/shared/review/submit_for_review.dart` | Shared use case: validate, stop on blocking findings, then submit. Same behaviour for every reviewable type. | REL-06, REC-09, STD-07 | P0 |
| 21 | `lib/domain/shared/review/validation_report.dart` | `ValidationFinding` (severity, code, subject, message, blocking) and `ValidationReport`. | REL-05, REC-09, STD-07 | P0 |
| 22 | `lib/domain/shared/value/entity_ref.dart` | Lightweight id plus label for relations shown in lists. | NFR-PER-02 | P0 |
| 23 | `lib/domain/shared/value/localized_name.dart` | Arabic name required, English optional; display falls back by language without ever altering stored values. | REF-08, NFR-USE-01 | P0 |
| 24 | `lib/domain/shared/value/provenance.dart` | Source, data release (with status) and quality note attached to a nutrient value, portion, allergen link or criterion. | FOOD-04, FOOD-06, FOOD-07, STD-10 | P0 |
| 25 | `lib/domain/shared/value/resource_abilities.dart` | Optional per-resource abilities (can review, can publish, authored by me). Missing or unknown permission data never grants a capability; authorship constraints remain server-enforced until exposed by the API. | AUTH-08, AUTH-09 | P1 |
| 26 | `lib/domain/shared/result.dart` | Sealed `Result<T>` (success or failure). | NFR-USE-03 | P0 |

#### Admin core (`lib/core/admin`)

*14 files (P0 12, P1 2, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/core/admin/module/admin_module.dart` | Descriptor each module exposes: id, title key, icon, navigation order, permissions that make it visible, its routes. Adding a module is one line in DI. | AUTH-08, NFR-MNT-01 | P0 |
| 2 | `lib/core/admin/module/admin_route_spec.dart` | Router-agnostic route description (name, path, builder, any-of permissions) that `admin_router.dart` adapts to `go_router`. | AUTH-08 | P0 |
| 3 | `lib/core/admin/navigation/admin_target.dart` | Typed navigation targets carrying ids only (release, source, recipe, food item, criterion, audit event, review queue), plus a factory from an audit `entity_type` string. | AUD-05, NFR-MNT-01 | P0 |
| 4 | `lib/core/admin/navigation/admin_navigator.dart` | Contract for navigating to a target; implemented in `lib/app/admin`, so no module imports another module's pages. | NFR-MNT-01 | P0 |
| 5 | `lib/core/admin/navigation/admin_home_target.dart` | Role to landing target: admin gets the dashboard, reviewer the review queue, editor the releases list. | ADM-01, REL-07 | P1 |
| 6 | `lib/core/admin/contracts/entity_lookup.dart` | `EntityLookup` contract, `LookupKind`, `LookupQuery`, `LookupItem`: paged search and by-id resolve for pickers. | REF-08, FOOD-10 | P0 |
| 7 | `lib/core/admin/contracts/lookup_registry.dart` | Maps each `LookupKind` to the provider implemented by the owning module; filled in DI. | NFR-MNT-01 | P0 |
| 8 | `lib/core/admin/contracts/review_queue_provider.dart` | Contract plus `ReviewQueueItem` for modules that have records awaiting review; the dashboard aggregates them without importing the modules. | REL-07, REC-10, STD-10 | P1 |
| 9 | `lib/core/admin/review/validation_report_parser.dart` | Tolerant data-layer parser for validation payloads shared by releases, recipes and criteria; returns the pure domain report type. | REL-05, STD-07 | P0 |
| 10 | `lib/core/admin/commands/command_runner.dart` | Wraps mutations for online checks and failure mapping; attaches an idempotency key only for backend-declared operations. Controllers never call a repository write directly. | NFR-REL-03, NFR-USE-03 | P0 |
| 11 | `lib/core/admin/commands/command_intent.dart` | Holds and reuses a key for a user intent only when its endpoint supports idempotency. | NFR-REL-03 | P0 |
| 12 | `lib/core/admin/commands/job_snapshot.dart` | Neutral job status (queued, running, succeeded, failed) with optional progress; modules map their own statuses to it. | NFR-PER-03 | P0 |
| 13 | `lib/core/admin/commands/job_poller.dart` | Polls a job with back-off until terminal, cancellable, survives screen rebuilds. Used only when OpenAPI declares a job status resource. | NFR-PER-03 | P0 |
| 14 | `lib/core/admin/failures/failure_mapper.dart` | Maps `ApiException` and error codes to the pure domain `AdminFailure` once, at the repository boundary. | NFR-USE-03, NFR-SEC-05 | P0 |

### D. Shared admin kit (shared/admin and shared/widgets/admin)

State bases and dumb widgets reused by every module. Widgets take state in and callbacks out, and own no business rules. Status is always icon plus text plus colour, never colour alone.

*30 files (P0 26, P1 3, P2 1)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/shared/admin/state/paged_list_cubit.dart` | Generic paged, searchable, filterable list: debounced search, cancels stale requests, keeps previous items on failure. | NFR-PER-02, FOOD-10 | P0 |
| 2 | `lib/shared/admin/state/entity_form_cubit.dart` | Create/update form base: input, client rules, submit through `CommandRunner`, server field errors kept in state. | NFR-USE-03, REF-08 | P0 |
| 3 | `lib/shared/admin/state/detail_cubit.dart` | Load-one base with refresh and reload-after-command. | NFR-USE-03 | P0 |
| 4 | `lib/shared/admin/state/server_field_errors.dart` | Maps server field errors (422) onto form field keys. | NFR-USE-03 | P0 |
| 5 | `lib/shared/admin/state/unsaved_changes_guard.dart` | Dirty tracking and a back-navigation prompt for long forms (recipe, criterion). | NFR-USE-03 | P1 |
| 6 | `lib/shared/admin/failure_message_resolver.dart` | Turns an `AdminFailure` into localized text, plus the request id and a retry hint. | NFR-USE-03, NFR-USE-01 | P0 |
| 7 | `lib/shared/widgets/admin/admin_page.dart` | Page frame: title, breadcrumbs, actions, offline and session notices. | NFR-USE-01 | P0 |
| 8 | `lib/shared/widgets/admin/adaptive_master_detail.dart` | List and detail side by side on wide screens, stacked on phones. | NFR-USE-01 | P0 |
| 9 | `lib/shared/widgets/admin/paged_list_view.dart` | Scrolling list bound to `PagedListCubit`, with loading, empty, failure and offline states. | NFR-PER-02 | P0 |
| 10 | `lib/shared/widgets/admin/async_state_view.dart` | One consistent rendering of loading, empty, failure and success. | NFR-USE-03 | P0 |
| 11 | `lib/shared/widgets/admin/failure_view.dart` | Localized failure with field details, request id and retry. | NFR-USE-03 | P0 |
| 12 | `lib/shared/widgets/admin/search_filter_bar.dart` | Debounced search plus filter chips. Arabic letter normalisation is done by the server. | FOOD-10, AUD-05 | P0 |
| 13 | `lib/shared/widgets/admin/status_badge.dart` | Badge with icon, text and tone; ships mappings for release, review and account statuses. | NFR-USE-04 | P0 |
| 14 | `lib/shared/widgets/admin/bilingual_name_field.dart` | Arabic (required) and English (optional) inputs with RTL/LTR handling. | REF-08, NFR-USE-01 | P0 |
| 15 | `lib/shared/widgets/admin/entity_picker_field.dart` | Searchable picker backed by the lookup registry; one widget for units, nutrients, groups, allergens, conditions, sources, releases, foods. | REF-08, FOOD-03 | P0 |
| 16 | `lib/shared/widgets/admin/confirm_dialog.dart` | Confirmation with an optional mandatory reason field. | REF-07, AUTH-07 | P0 |
| 17 | `lib/shared/widgets/admin/permission_gate.dart` | Hides or disables a control by permission and explains why. A hint only; the server enforces. | AUTH-08 | P0 |
| 18 | `lib/shared/widgets/admin/active_toggle_tile.dart` | Deactivate or reactivate with the explanation that history is kept. | REF-07, FOOD-02 | P0 |
| 19 | `lib/shared/widgets/admin/form_section_card.dart` | Titled, collapsible card for long forms. | NFR-USE-01 | P0 |
| 20 | `lib/shared/widgets/admin/provenance_chip.dart` | Source and release chip that links to the release through `AdminNavigator`. | FOOD-04, FOOD-06, FOOD-07 | P0 |
| 21 | `lib/shared/widgets/admin/value_quality_marker.dart` | Distinguishes true zero, unavailable, unknown, not applicable and estimated, never by colour alone. | NFR-USE-04, FOOD-05 | P0 |
| 22 | `lib/shared/widgets/admin/review_lifecycle_stepper.dart` | Shows where a record is in draft, review, approved, published. | REL-06 to REL-08, REC-10 | P0 |
| 23 | `lib/shared/widgets/admin/review_decision_sheet.dart` | Reviewer picks a decision and writes the comment; used by releases, recipes and criteria. | REL-07, REC-10, STD-10, AUD-03 | P0 |
| 24 | `lib/shared/widgets/admin/validation_report_view.dart` | Findings grouped by severity and subject, blocking ones first. | REL-05, REC-09, STD-07 | P0 |
| 25 | `lib/shared/widgets/admin/record_diff_view.dart` | Old and new values side by side, for audit entries and release comparison. | AUD-05, REL-11 | P1 |
| 26 | `lib/shared/widgets/admin/job_progress_card.dart` | Status, progress and result of a background job. | NFR-PER-03 | P0 |
| 27 | `lib/shared/widgets/admin/download_result_tile.dart` | File name, size and save/share action for an exported file, saved through `SafeFileWriter`. | AUD-06, ADM-05 | P2 |
| 28 | `lib/shared/widgets/admin/access_denied_view.dart` | Shown when the role lacks permission or the server returns 403. | AUTH-08 | P0 |
| 29 | `lib/shared/widgets/admin/sensitive_content_guard.dart` | Wraps screens that show member health data so they are excluded from screenshots and recents, through `core/platform/screen_protection.dart`, where the platform supports it. | NFR-SEC-04 | P1 |
| 30 | `lib/shared/widgets/admin/display_preferences_menu.dart` | Language and theme switch, used on the sign-in screen and in the navigation shell. Changing the language never changes stored values. | NFR-USE-01 | P0 |

### E. Application entry, shell, theme, localization, DI and tooling

The only place where modules meet the application: entry point, bootstrap, shell, router, composition root, theme, localization and project files. Device services are in section F.

*18 files (P0 18, P1 0, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `pubspec.yaml` | Package manifest. Runtime: `flutter_bloc`, `go_router`, `dio`, `uuid`, `intl`, `flutter_localizations`, `connectivity_plus`, `flutter_secure_storage`, `shared_preferences`, `path_provider`, `package_info_plus`, `file_picker`. Dev: `bloc_test`, `mocktail`, `yaml`. Versions are fixed in one review before the first build. Created by `flutter create`, then edited. | NFR-COMP-01 | P0 |
| 2 | `analysis_options.yaml` | Lint rules: `always_use_package_imports`, `avoid_print`, strict casts and inference. Import boundaries are enforced by `admin_layering_test.dart`, not by lints. | NFR-MNT-01 | P0 |
| 3 | `lib/main.dart` | Entry point: runs `bootstrap`, then `AdminApp`. No logic. | NFR-MNT-01 | P0 |
| 4 | `lib/app/bootstrap.dart` | Startup in a fixed order: bindings, `ApiConfig` validation (invalid shows `StartupErrorScreen` and nothing else), composition root, dictionaries, display preferences, session restore before the first frame. Errors outside the widget tree go to the redacted logger only. | NFR-SEC-01, AUTH-10, NFR-REL-02 | P0 |
| 5 | `lib/app/admin_app.dart` | Root widget: router, theme, localization delegates and text direction (right-to-left for Arabic). Shows a neutral loading view while the session is restoring. Modules appear only through the `AdminModule` list from DI. | NFR-USE-01, AUTH-08 | P0 |
| 6 | `lib/app/startup_error_screen.dart` | Shown instead of the app when the API address is missing, or not HTTPS outside debug builds. Says what to configure and shows no secrets. | NFR-SEC-01, NFR-MNT-04 | P0 |
| 7 | `lib/app/admin_navigation_shell.dart` | Signed-in frame: navigation rail or drawer listing only the modules the session may see, session menu, display preferences menu, banners. | AUTH-08, NFR-USE-01 | P0 |
| 8 | `lib/app/admin_router.dart` | Composes module routes (sign-in and password reset are public, everything else sits behind the guard), unknown-route fallback and typed route constants. | NFR-MNT-01 | P0 |
| 9 | `lib/app/admin_route_guard.dart` | Redirects: signed out goes to sign-in and remembers a validated return path; missing permission goes to access denied; update required goes to the update screen. | AUTH-03, AUTH-08, MOB-10 | P0 |
| 10 | `lib/app/admin_navigator_impl.dart` | Implements `AdminNavigator` over the router. | NFR-MNT-01 | P0 |
| 11 | `lib/app/admin_session_banner.dart` | Banner for offline, expired, unverified (offline start) and update-required states; one banner at a time, most severe first. | AUTH-10, NFR-REL-02 | P0 |
| 12 | `lib/core/di/admin_providers.dart` | Composition root: platform services, preferences, secure store, session, Dio, `ApiConsumer`, data sources, repositories, use cases, lookup and review-queue registries, module list. The only file that sees every module. | NFR-MNT-01 | P0 |
| 13 | `lib/config/theme/admin_tokens.dart` | Spacing, radii, breakpoints (used by `adaptive_master_detail`) and semantic tone colours for status, in light and dark values. Tones are always paired with an icon and a label elsewhere. | NFR-USE-01, NFR-USE-04 | P0 |
| 14 | `lib/config/theme/admin_theme.dart` | Light and dark `ThemeData` built from the tokens, with a type scale that works for Arabic and Latin text. | NFR-USE-01, NFR-USE-04 | P0 |
| 15 | `lib/config/localization/admin_localizations.dart` | Localization delegate and lookup over the two dictionaries: Arabic and English only, direction follows the language, a missing key fails in debug and falls back to English in release. Dates and numbers are formatted per language; stored values are untouched. | NFR-USE-01 | P0 |
| 16 | `lib/config/localization/dictionaries/en_admin_strings.dart` | All English admin strings, grouped per module, plus server error code messages. | NFR-USE-01 | P0 |
| 17 | `lib/config/localization/dictionaries/ar_admin_strings.dart` | Arabic counterpart; every key exists in both files (checked by a parity test). | NFR-USE-01 | P0 |
| 18 | `tool/sync_openapi.sh` | Accepts a backend root, copies `<backend-root>/docs/api/openapi.yaml` into `test/fixtures/openapi.yaml`, and fails clearly if the source is missing. | NFR-MNT-02 | P0 |

### F. Device services and display preferences (core/network, core/platform, config/preferences)

Everything the application needs from the device, behind small contracts so tests can fake them. Only `core/di/admin_providers.dart` constructs the implementations.

*6 files (P0 4, P1 1, P2 1)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/core/network/connectivity_checker.dart` | `ConnectivityChecker` contract (current state and change stream) with the `connectivity_plus` implementation. Used by `CommandRunner`, the session restorer and the banner. Reaching the API is still proven only by a real call. | NFR-REL-02 | P0 |
| 2 | `lib/core/platform/secure_storage.dart` | Narrow contract (read, write, delete) over platform secure storage. Used only by the session token store; nothing else is stored securely. | NFR-SEC-05 | P0 |
| 3 | `lib/core/platform/preferences_store.dart` | Plain key-value store for non-sensitive display preferences (language, theme mode). Never holds tokens, content or health data. | NFR-SEC-04, NFR-USE-01 | P0 |
| 4 | `lib/core/platform/screen_protection.dart` | Contract and implementation that exclude the window from screenshots and the app switcher where the platform supports it; a no-op elsewhere. | NFR-SEC-04 | P1 |
| 5 | `lib/core/platform/safe_file_writer.dart` | Writes a downloaded export to a temporary file, then moves it into place. Sanitised name; never overwrites silently. | AUD-06, ADM-05 | P2 |
| 6 | `lib/config/preferences/display_preferences_controller.dart` | Cubit holding display language and theme mode, restored at start (device language if supported, otherwise Arabic) and saved on change. Also the language reader for `locale_interceptor`. | NFR-USE-01 | P0 |

### 1. Authentication and own account (features/admin/auth)

Staff sign-in, password reset, own account, client-version gate. Uses 9 routes from `public.php` and `account.php`. Member-only routes (registration, closure request, data export) are not used by the app.

*21 files (P0 19, P1 1, P2 1)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/auth/domain/staff_account.dart` | Profile of the signed-in staff member: id, display name, contact, role, status. | AUTH-05 | P0 |
| 2 | `lib/features/admin/auth/domain/auth_repository.dart` | Contract: sign in, sign out, request and perform password reset, change password, show and update account, rotate token. | AUTH-03, AUTH-04, AUTH-05, AUTH-10 | P0 |
| 3 | `lib/features/admin/auth/domain/client_compatibility.dart` | Compatible, update required (with minimum version) or unknown. | MOB-10 | P0 |
| 4 | `lib/features/admin/auth/application/sign_in_staff.dart` | Signs in, rejects accounts whose role is `member` (and revokes the new token), stores the token, establishes the session. | AUTH-03, AUTH-12 | P0 |
| 5 | `lib/features/admin/auth/application/sign_out_staff.dart` | Revokes the server token best-effort, then always clears local token and session, even offline. | AUTH-03, AUTH-10 | P0 |
| 6 | `lib/features/admin/auth/application/token_rotation_service.dart` | Rotates the access token on resume when older than policy; failure keeps the session until a 401. | AUTH-10 | P1 |
| 7 | `lib/features/admin/auth/application/client_compatibility_checker.dart` | Checks the version endpoint at start and after reconnect; blocks admin commands when an update is required. | MOB-10 | P0 |
| 8 | `lib/features/admin/auth/data/auth_remote_data_source.dart` | Calls login, logout, password reset request and reset, password change, account show/update, token rotation, version. | AUTH-03, AUTH-04, AUTH-05, AUTH-10, MOB-10 | P0 |
| 9 | `lib/features/admin/auth/data/staff_account_model.dart` | DTO and mapper for the account resource; maps role and status defensively. | AUTH-05 | P0 |
| 10 | `lib/features/admin/auth/data/login_response_model.dart` | DTO for token plus account plus optional permissions. | AUTH-03, AUTH-08 | P0 |
| 11 | `lib/features/admin/auth/data/auth_repository_impl.dart` | Implements the contract and maps failures. | AUTH-03 | P0 |
| 12 | `lib/features/admin/auth/presentation/login_screen.dart` | Sign-in screen with specific, localized error messages and the display preferences menu. | AUTH-03, NFR-USE-03 | P0 |
| 13 | `lib/features/admin/auth/presentation/login_controller.dart` | Sign-in state; calls `SignInStaff` only. | AUTH-03 | P0 |
| 14 | `lib/features/admin/auth/presentation/password_reset_request_screen.dart` | Asks for the contact used on the account and starts a reset. | AUTH-04 | P0 |
| 15 | `lib/features/admin/auth/presentation/password_reset_screen.dart` | Completes the reset with the verification code and the new password. | AUTH-04 | P0 |
| 16 | `lib/features/admin/auth/presentation/password_reset_controller.dart` | State for the two reset steps. | AUTH-04 | P0 |
| 17 | `lib/features/admin/auth/presentation/account_screen.dart` | Own profile, allowed edits, change password, sign out. | AUTH-05, AUTH-04 | P0 |
| 18 | `lib/features/admin/auth/presentation/account_controller.dart` | State for the account screen. | AUTH-05 | P0 |
| 19 | `lib/features/admin/auth/presentation/update_required_screen.dart` | Explains that the app version is no longer supported and blocks admin actions. | MOB-10 | P0 |
| 20 | `lib/features/admin/auth/presentation/auth_module.dart` | Module registration: public routes (`/login`, reset) and account route. | AUTH-03 | P0 |
| 21 | `lib/features/admin/auth/presentation/verify_contact_screen.dart` | Contact verification, only if policy requires it for staff accounts. | AUTH-02 | P2 |

### 2. Reference data (features/admin/reference_data)

Units, nutrients, food groups and allergens (25 routes in `staff/reference.php`).

*34 files (P0 34, P1 0, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/reference_data/domain/measurement_unit.dart` | Unit with code, names, dimension, base unit and conversion factor, active flag. | REF-01, REF-08 | P0 |
| 2 | `lib/features/admin/reference_data/domain/nutrient.dart` | Nutrient with code, names, group, unit, description, parent, active flag. | REF-02, REF-08 | P0 |
| 3 | `lib/features/admin/reference_data/domain/food_group.dart` | Food group node with parent and active flag. | REF-03, REF-08 | P0 |
| 4 | `lib/features/admin/reference_data/domain/allergen.dart` | Allergen catalogue entry. | REF-04, REF-08 | P0 |
| 5 | `lib/features/admin/reference_data/domain/unit_dimension.dart` | Dimension of a unit (mass, volume, energy, count and so on); conversion is only allowed within one dimension. | REF-01 | P0 |
| 6 | `lib/features/admin/reference_data/domain/nutrient_group.dart` | Nutrient grouping used for display and filtering. | REF-02 | P0 |
| 7 | `lib/features/admin/reference_data/domain/measurement_unit_repository.dart` | Contract: list, get, create, update, deactivate, reactivate. | REF-01, REF-07 | P0 |
| 8 | `lib/features/admin/reference_data/domain/nutrient_repository.dart` | Same contract for nutrients. | REF-02, REF-07 | P0 |
| 9 | `lib/features/admin/reference_data/domain/food_group_repository.dart` | Same contract plus move to another parent. | REF-03, REF-07 | P0 |
| 10 | `lib/features/admin/reference_data/domain/allergen_repository.dart` | Same contract for allergens. | REF-04, REF-07 | P0 |
| 11 | `lib/features/admin/reference_data/application/food_group_tree_builder.dart` | Builds the tree from the flat list for display and for the cycle pre-check. | REF-03 | P0 |
| 12 | `lib/features/admin/reference_data/application/reference_data_form_rules.dart` | Client pre-checks: Arabic name, factor greater than zero, base unit in the same dimension, move not into a descendant. The server rules remain authoritative. | REF-01, REF-03, REF-08 | P0 |
| 13 | `lib/features/admin/reference_data/data/measurement_unit_model.dart` | DTO and mapper. | REF-01 | P0 |
| 14 | `lib/features/admin/reference_data/data/nutrient_model.dart` | DTO and mapper. | REF-02 | P0 |
| 15 | `lib/features/admin/reference_data/data/food_group_model.dart` | DTO and mapper. | REF-03 | P0 |
| 16 | `lib/features/admin/reference_data/data/allergen_model.dart` | DTO and mapper. | REF-04 | P0 |
| 17 | `lib/features/admin/reference_data/data/reference_data_remote_data_source.dart` | All 25 routes of `reference.php`. | REF-01 to REF-04, REF-07 | P0 |
| 18 | `lib/features/admin/reference_data/data/measurement_unit_repository_impl.dart` | Implements the contract and maps failures. | REF-01 | P0 |
| 19 | `lib/features/admin/reference_data/data/nutrient_repository_impl.dart` | Implements the contract and maps failures. | REF-02 | P0 |
| 20 | `lib/features/admin/reference_data/data/food_group_repository_impl.dart` | Implements the contract and maps failures. | REF-03 | P0 |
| 21 | `lib/features/admin/reference_data/data/allergen_repository_impl.dart` | Implements the contract and maps failures. | REF-04 | P0 |
| 22 | `lib/features/admin/reference_data/data/reference_data_lookups.dart` | `EntityLookup` providers for unit, nutrient, food group and allergen pickers. | REF-08 | P0 |
| 23 | `lib/features/admin/reference_data/presentation/reference_data_hub_screen.dart` | Tabbed hub with master-detail layout. | REF-01 to REF-04 | P0 |
| 24 | `lib/features/admin/reference_data/presentation/units_tab.dart` | Paged list of units with filter by dimension and status. | REF-01 | P0 |
| 25 | `lib/features/admin/reference_data/presentation/nutrients_tab.dart` | Paged list of nutrients with filter by group. | REF-02 | P0 |
| 26 | `lib/features/admin/reference_data/presentation/food_groups_tab.dart` | Tree view of groups. | REF-03 | P0 |
| 27 | `lib/features/admin/reference_data/presentation/allergens_tab.dart` | Paged list of allergens. | REF-04 | P0 |
| 28 | `lib/features/admin/reference_data/presentation/unit_form_sheet.dart` | Create or edit a unit. | REF-01, REF-08 | P0 |
| 29 | `lib/features/admin/reference_data/presentation/nutrient_form_sheet.dart` | Create or edit a nutrient. | REF-02, REF-08 | P0 |
| 30 | `lib/features/admin/reference_data/presentation/food_group_form_sheet.dart` | Create or edit a group. | REF-03, REF-08 | P0 |
| 31 | `lib/features/admin/reference_data/presentation/food_group_move_sheet.dart` | Choose a new parent; descendants are not offered. | REF-03 | P0 |
| 32 | `lib/features/admin/reference_data/presentation/allergen_form_sheet.dart` | Create or edit an allergen. | REF-04, REF-08 | P0 |
| 33 | `lib/features/admin/reference_data/presentation/food_group_tree_controller.dart` | Loads the tree and performs the move after the pre-check. | REF-03 | P0 |
| 34 | `lib/features/admin/reference_data/presentation/reference_data_module.dart` | Module registration and routes. | REF-01 to REF-04 | P0 |

### 3. Health conditions, indicators and stages (features/admin/medical_content)

The 16 routes of `staff/medical-content.php`. Criteria that use these records are in the `standards` module.

*26 files (P0 19, P1 7, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/medical_content/domain/health_condition.dart` | Condition with names, category (allergy conditions included) and active flag. | REF-05, REF-08 | P0 |
| 2 | `lib/features/admin/medical_content/domain/health_indicator.dart` | Indicator with names, type, value kind, default unit and active flag. | REF-06, REF-08 | P0 |
| 3 | `lib/features/admin/medical_content/domain/disease_stage.dart` | Stage of a condition with sequence and names. | STD-03 | P1 |
| 4 | `lib/features/admin/medical_content/domain/condition_category.dart` | Category of a condition (disease, disorder, allergy and so on). | REF-05 | P0 |
| 5 | `lib/features/admin/medical_content/domain/indicator_type.dart` | Laboratory, vital sign or anthropometric. | REF-06 | P0 |
| 6 | `lib/features/admin/medical_content/domain/health_condition_repository.dart` | Contract: list, get, create, update, deactivate, reactivate. | REF-05, REF-07 | P0 |
| 7 | `lib/features/admin/medical_content/domain/health_indicator_repository.dart` | Same contract for indicators. | REF-06, REF-07 | P0 |
| 8 | `lib/features/admin/medical_content/domain/disease_stage_repository.dart` | Contract: list by condition, get, create, update. | STD-03 | P1 |
| 9 | `lib/features/admin/medical_content/application/medical_form_rules.dart` | Client pre-checks: Arabic name, default unit consistent with value kind, stage sequence. | REF-06, REF-08, STD-03 | P0 |
| 10 | `lib/features/admin/medical_content/data/health_condition_model.dart` | DTO and mapper. | REF-05 | P0 |
| 11 | `lib/features/admin/medical_content/data/health_indicator_model.dart` | DTO and mapper. | REF-06 | P0 |
| 12 | `lib/features/admin/medical_content/data/disease_stage_model.dart` | DTO and mapper. | STD-03 | P1 |
| 13 | `lib/features/admin/medical_content/data/medical_content_remote_data_source.dart` | All 16 routes of `medical-content.php`. | REF-05, REF-06, REF-07, STD-03 | P0 |
| 14 | `lib/features/admin/medical_content/data/health_condition_repository_impl.dart` | Implements the contract and maps failures. | REF-05 | P0 |
| 15 | `lib/features/admin/medical_content/data/health_indicator_repository_impl.dart` | Implements the contract and maps failures. | REF-06 | P0 |
| 16 | `lib/features/admin/medical_content/data/disease_stage_repository_impl.dart` | Implements the contract and maps failures. | STD-03 | P1 |
| 17 | `lib/features/admin/medical_content/data/medical_content_lookups.dart` | `EntityLookup` providers for condition, indicator and stage pickers. | REF-08 | P0 |
| 18 | `lib/features/admin/medical_content/presentation/medical_content_hub_screen.dart` | Tabbed hub for conditions and indicators. | REF-05, REF-06 | P0 |
| 19 | `lib/features/admin/medical_content/presentation/conditions_tab.dart` | Paged list of conditions with filter by category and status. | REF-05 | P0 |
| 20 | `lib/features/admin/medical_content/presentation/indicators_tab.dart` | Paged list of indicators with filter by type. | REF-06 | P0 |
| 21 | `lib/features/admin/medical_content/presentation/condition_detail_screen.dart` | Condition detail with its stages. | STD-03 | P1 |
| 22 | `lib/features/admin/medical_content/presentation/condition_form_sheet.dart` | Create or edit a condition. | REF-05, REF-08 | P0 |
| 23 | `lib/features/admin/medical_content/presentation/indicator_form_sheet.dart` | Create or edit an indicator. | REF-06, REF-08 | P0 |
| 24 | `lib/features/admin/medical_content/presentation/stage_form_sheet.dart` | Create or edit a stage. | STD-03 | P1 |
| 25 | `lib/features/admin/medical_content/presentation/condition_detail_controller.dart` | Loads a condition and its stages. | STD-03 | P1 |
| 26 | `lib/features/admin/medical_content/presentation/medical_content_module.dart` | Module registration and routes. | REF-05, REF-06 | P0 |

### 4. Sources and data releases (features/admin/governance)

The 20 routes of `staff/governance.php`: data sources (which also serve as standard references, STD-01) and the release lifecycle (draft, import, validation, review, publish, archive, correction, comparison). A published release is never editable.

*43 files (P0 33, P1 9, P2 1)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/governance/domain/data_source.dart` | Source with name, publisher, type, year, URL, citation text, accessed date, licence, reliability note, usage count. | REL-01, REL-02, STD-01 | P0 |
| 2 | `lib/features/admin/governance/domain/data_release.dart` | Release with source, version label, date, notes, status, counts and operational flag. | REL-03 | P0 |
| 3 | `lib/features/admin/governance/domain/release_import.dart` | Import record: file, status, processed and total counts, timestamps. | REL-04, NFR-PER-03 | P0 |
| 4 | `lib/features/admin/governance/domain/release_inspection.dart` | Reviewer's inspection summary: records by type, value-to-source coverage, consistency checks. | AUD-02 | P1 |
| 5 | `lib/features/admin/governance/domain/release_comparison.dart` | Added, modified and deleted records and value differences between two releases of one source. | REL-11 | P1 |
| 6 | `lib/features/admin/governance/domain/publisher_type.dart` | Publisher type of a source. | REL-01 | P0 |
| 7 | `lib/features/admin/governance/domain/source_type.dart` | Type of a source. | REL-01 | P0 |
| 8 | `lib/features/admin/governance/domain/import_status.dart` | Queued, running, completed, failed. | REL-04, NFR-PER-03 | P0 |
| 9 | `lib/features/admin/governance/domain/data_source_repository.dart` | Contract: list, get, create, update, delete (refused while in use). | REL-01, REL-02 | P0 |
| 10 | `lib/features/admin/governance/domain/data_release_repository.dart` | Contract: list, get, create draft, update draft, inspect, compare. | REL-03, AUD-02, REL-11 | P0 |
| 11 | `lib/features/admin/governance/domain/release_workflow_repository.dart` | Extends `ReviewableGateway<DataRelease>` with publish, archive, create correction, select operational release. | REL-06 to REL-10, REL-12, REL-09, AUD-04 | P0 |
| 12 | `lib/features/admin/governance/domain/release_import_repository.dart` | Contract: start an import with progress, read import status. | REL-04, REL-05 | P0 |
| 13 | `lib/features/admin/governance/application/release_lifecycle.dart` | Client table of allowed actions per release status, role and hint (submit, review, publish, archive, correct). Server remains authoritative. | REL-06 to REL-10, AUTH-09 | P0 |
| 14 | `lib/features/admin/governance/application/publish_release.dart` | Publishes an approved release; applies one idempotency key per intent only if the backend contract declares support; surfaces `release not publishable` with findings and treats publish as atomic. | REL-08, NFR-REL-03, DAT-07 | P0 |
| 15 | `lib/features/admin/governance/application/import_release_batch.dart` | Uploads a batch with progress; follows job status, cancel and resume only where the backend contract exposes those operations. | REL-04, NFR-PER-03, NFR-REL-03 | P0 |
| 16 | `lib/features/admin/governance/application/compare_releases.dart` | Allows comparison only for two releases of the same source, then requests the diff. | REL-11 | P1 |
| 17 | `lib/features/admin/governance/application/release_issue_grouping.dart` | Groups and sorts validation findings by severity, record type and rule for the report view. | REL-05 | P0 |
| 18 | `lib/features/admin/governance/data/data_source_model.dart` | DTO and mapper. | REL-01 | P0 |
| 19 | `lib/features/admin/governance/data/data_release_model.dart` | DTO and mapper. | REL-03 | P0 |
| 20 | `lib/features/admin/governance/data/release_import_model.dart` | DTO and mapper. | REL-04 | P0 |
| 21 | `lib/features/admin/governance/data/release_inspection_model.dart` | DTO and mapper. | AUD-02 | P1 |
| 22 | `lib/features/admin/governance/data/release_comparison_model.dart` | DTO and mapper. | REL-11 | P1 |
| 23 | `lib/features/admin/governance/data/governance_remote_data_source.dart` | All 20 routes of `governance.php`. | REL-01 to REL-12 | P0 |
| 24 | `lib/features/admin/governance/data/data_source_repository_impl.dart` | Implements the contract; maps `source in use`. | REL-02 | P0 |
| 25 | `lib/features/admin/governance/data/data_release_repository_impl.dart` | Implements the contract and maps failures. | REL-03 | P0 |
| 26 | `lib/features/admin/governance/data/release_workflow_repository_impl.dart` | Implements the workflow contract; maps invalid transition, separation of duties, not publishable. | REL-06 to REL-10, AUTH-09 | P0 |
| 27 | `lib/features/admin/governance/data/release_import_repository_impl.dart` | Implements the contract; multipart upload with progress. | REL-04, NFR-PER-03 | P0 |
| 28 | `lib/features/admin/governance/data/governance_lookups.dart` | `EntityLookup` providers for source and release pickers. | REL-03 | P0 |
| 29 | `lib/features/admin/governance/data/governance_review_queue_provider.dart` | Releases in review, for the dashboard queue. | REL-07 | P1 |
| 30 | `lib/features/admin/governance/presentation/data_sources_screen.dart` | Source list with master-detail. | REL-01, REL-02 | P0 |
| 31 | `lib/features/admin/governance/presentation/data_source_form_sheet.dart` | Create or edit a source (metadata only; history preserved). | REL-01, REL-02 | P0 |
| 32 | `lib/features/admin/governance/presentation/releases_screen.dart` | Release list filtered by status and source. | REL-03 | P0 |
| 33 | `lib/features/admin/governance/presentation/release_detail_screen.dart` | Tabs: overview, import and validation, inspection, comparison, history (link to audit). | REL-03 to REL-11 | P0 |
| 34 | `lib/features/admin/governance/presentation/release_form_sheet.dart` | Create or edit a draft release; disabled with explanation once the release is no longer a draft. | REL-03, DAT-04 | P0 |
| 35 | `lib/features/admin/governance/presentation/release_import_panel.dart` | Choose a file, see progress and result, open the validation report. | REL-04, REL-05, NFR-PER-03 | P0 |
| 36 | `lib/features/admin/governance/presentation/release_inspection_view.dart` | Inspection summary for the reviewer. | AUD-02 | P1 |
| 37 | `lib/features/admin/governance/presentation/release_comparison_screen.dart` | Diff view between two releases. | REL-11 | P1 |
| 38 | `lib/features/admin/governance/presentation/release_action_bar.dart` | Submit, review, publish, archive, create correction; only the actions the lifecycle allows, each with its reason when disabled. | REL-06 to REL-10, REL-09, AUD-04 | P0 |
| 39 | `lib/features/admin/governance/presentation/release_detail_controller.dart` | Loads a release and runs the lifecycle commands through `CommandRunner`. | REL-06 to REL-10 | P0 |
| 40 | `lib/features/admin/governance/presentation/release_import_controller.dart` | Import state: choosing, uploading, processing, finished, failed. | REL-04, NFR-PER-03 | P0 |
| 41 | `lib/features/admin/governance/presentation/release_comparison_controller.dart` | Chooses the comparison pair and loads the diff. | REL-11 | P1 |
| 42 | `lib/features/admin/governance/presentation/operational_release_dialog.dart` | Re-select an earlier published release as operational, with a recorded reason. | REL-12 | P2 |
| 43 | `lib/features/admin/governance/presentation/governance_module.dart` | Module registration and routes. | REL-01 to REL-12 | P0 |

### 5. Audit log (features/admin/audit)

The 3 routes of `staff/audit.php`. Read-only by design: the repository contract has no write method (the server log is append-only).

*17 files (P0 0, P1 15, P2 2)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/audit/domain/audit_event.dart` | Actor, time, event type, action, entity, release, decision, comment, old and new data as returned (already redacted by the server). | AUD-01, AUD-05 | P1 |
| 2 | `lib/features/admin/audit/domain/audit_filter.dart` | Filter by entity, release, actor, event type and date range. | AUD-05 | P1 |
| 3 | `lib/features/admin/audit/domain/audit_action.dart` | Audit action names. | AUD-01 | P1 |
| 4 | `lib/features/admin/audit/domain/audit_entity_type.dart` | Audited entity types. | AUD-01 | P1 |
| 5 | `lib/features/admin/audit/domain/audit_event_type.dart` | Audited event types. | AUD-01 | P1 |
| 6 | `lib/features/admin/audit/domain/audit_repository.dart` | Contract: list, show, export. No create, update or delete. | AUD-05, DAT-05 | P1 |
| 7 | `lib/features/admin/audit/application/audit_export_service.dart` | Requests an export and saves it through `SafeFileWriter`. | AUD-06 | P2 |
| 8 | `lib/features/admin/audit/data/audit_event_model.dart` | DTO and mapper. | AUD-05 | P1 |
| 9 | `lib/features/admin/audit/data/audit_remote_data_source.dart` | All 3 routes of `audit.php`. | AUD-05, AUD-06 | P1 |
| 10 | `lib/features/admin/audit/data/audit_repository_impl.dart` | Implements the contract and maps failures. | AUD-05 | P1 |
| 11 | `lib/features/admin/audit/presentation/audit_log_screen.dart` | Paged log with filters. | AUD-05 | P1 |
| 12 | `lib/features/admin/audit/presentation/audit_filter_bar.dart` | Entity, release, actor, type and date filters; the actor picker uses the lookup registry. | AUD-05 | P1 |
| 13 | `lib/features/admin/audit/presentation/audit_event_tile.dart` | One entry; opens the entity through `AdminTarget`. | AUD-05 | P1 |
| 14 | `lib/features/admin/audit/presentation/audit_event_detail_sheet.dart` | Entry detail with old and new values in the shared diff view. | AUD-05, AUD-01 | P1 |
| 15 | `lib/features/admin/audit/presentation/audit_log_controller.dart` | Paged log state on `PagedListCubit`. | AUD-05 | P1 |
| 16 | `lib/features/admin/audit/presentation/audit_export_action.dart` | Export button, permission-gated. | AUD-06 | P2 |
| 17 | `lib/features/admin/audit/presentation/audit_module.dart` | Module registration and routes. | AUD-05 | P1 |

### 6. Food items (features/admin/food_catalog)

The 24 routes of `staff/food-catalog.php`: items, nutrient values, household portions, allergen links, duplicate detection, completeness. Every value, portion and positive allergen claim carries a source and release.

*47 files (P0 36, P1 11, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/food_catalog/domain/food_item.dart` | Item with code, names, group, type, edible portion percentage, description, active flag, completeness summary. | FOOD-01, FOOD-02, FOOD-03 | P0 |
| 2 | `lib/features/admin/food_catalog/domain/food_nutrient_value.dart` | Value per nutrient and food state with amount, unit, explicit basis, status, quality note, provenance. | FOOD-04, FOOD-05 | P0 |
| 3 | `lib/features/admin/food_catalog/domain/food_portion.dart` | Household portion per item with quantity, gram equivalent, state, default flag, provenance. | FOOD-06 | P0 |
| 4 | `lib/features/admin/food_catalog/domain/food_allergen_link.dart` | Allergen link with presence type, provenance and note. | FOOD-07 | P0 |
| 5 | `lib/features/admin/food_catalog/domain/food_item_detail.dart` | Aggregate of item, values, portions and allergen links for the detail screen. | FOOD-11 | P0 |
| 6 | `lib/features/admin/food_catalog/domain/duplicate_candidate.dart` | Possible duplicate with the matching reasons; never merged automatically. | FOOD-08 | P1 |
| 7 | `lib/features/admin/food_catalog/domain/completeness_issue.dart` | Missing values, portions or documented allergen information, with the effect on safe use in generation. | FOOD-09 | P1 |
| 8 | `lib/features/admin/food_catalog/domain/nutrient_value_status.dart` | Measured (including a true zero), unavailable, unknown, not applicable, estimated. | FOOD-04, FOOD-05 | P0 |
| 9 | `lib/features/admin/food_catalog/domain/completeness_gap.dart` | Kind of gap behind a completeness issue. | FOOD-09 | P1 |
| 10 | `lib/features/admin/food_catalog/domain/food_item_repository.dart` | Contract: list, get, create, update, deactivate, reactivate, duplicates, completeness. | FOOD-01, FOOD-02, FOOD-08, FOOD-09 | P0 |
| 11 | `lib/features/admin/food_catalog/domain/food_nutrient_value_repository.dart` | Contract: list, get, create, update, delete for one item. | FOOD-04, FOOD-05 | P0 |
| 12 | `lib/features/admin/food_catalog/domain/food_portion_repository.dart` | Contract: list, get, create, update, delete, set default. | FOOD-06 | P0 |
| 13 | `lib/features/admin/food_catalog/domain/food_allergen_repository.dart` | Contract: list, get, create, update, delete. | FOOD-07 | P0 |
| 14 | `lib/features/admin/food_catalog/application/load_food_item_detail.dart` | Loads item, values, portions and allergens in parallel and assembles `FoodItemDetail`; one section failing does not hide the others. | FOOD-11 | P0 |
| 15 | `lib/features/admin/food_catalog/application/food_form_rules.dart` | Client pre-checks: Arabic name, edible percentage 0 to 100, non-negative values, explicit basis, one default portion. | FOOD-01, FOOD-04, FOOD-06 | P0 |
| 16 | `lib/features/admin/food_catalog/application/provenance_policy.dart` | Flags values, portions and positive allergen claims that lack source and release, before review and publish. | FOOD-04, FOOD-06, FOOD-07 | P1 |
| 17 | `lib/features/admin/food_catalog/application/completeness_summarizer.dart` | Turns issues into per-item badges and the unsafe-for-generation explanation. | FOOD-09 | P1 |
| 18 | `lib/features/admin/food_catalog/data/food_item_model.dart` | DTO and mapper. | FOOD-01 | P0 |
| 19 | `lib/features/admin/food_catalog/data/food_nutrient_value_model.dart` | DTO and mapper. | FOOD-04 | P0 |
| 20 | `lib/features/admin/food_catalog/data/food_portion_model.dart` | DTO and mapper. | FOOD-06 | P0 |
| 21 | `lib/features/admin/food_catalog/data/food_allergen_link_model.dart` | DTO and mapper. | FOOD-07 | P0 |
| 22 | `lib/features/admin/food_catalog/data/duplicate_candidate_model.dart` | DTO and mapper. | FOOD-08 | P1 |
| 23 | `lib/features/admin/food_catalog/data/completeness_issue_model.dart` | DTO and mapper. | FOOD-09 | P1 |
| 24 | `lib/features/admin/food_catalog/data/food_catalog_remote_data_source.dart` | All 24 routes of `food-catalog.php`. | FOOD-01 to FOOD-09 | P0 |
| 25 | `lib/features/admin/food_catalog/data/food_item_repository_impl.dart` | Implements the contract and maps failures. | FOOD-01 | P0 |
| 26 | `lib/features/admin/food_catalog/data/food_nutrient_value_repository_impl.dart` | Implements the contract and maps failures. | FOOD-04 | P0 |
| 27 | `lib/features/admin/food_catalog/data/food_portion_repository_impl.dart` | Implements the contract; maps unit mismatch. | FOOD-06 | P0 |
| 28 | `lib/features/admin/food_catalog/data/food_allergen_repository_impl.dart` | Implements the contract and maps failures. | FOOD-07 | P0 |
| 29 | `lib/features/admin/food_catalog/data/food_catalog_lookups.dart` | `EntityLookup` provider for the food item picker. | FOOD-10 | P0 |
| 30 | `lib/features/admin/food_catalog/presentation/food_items_screen.dart` | Paged list searchable by name, code, group and type, with status and completeness filters. | FOOD-10, FOOD-09 | P0 |
| 31 | `lib/features/admin/food_catalog/presentation/food_item_detail_screen.dart` | Tabs: overview, nutrients, portions, allergens, with provenance on every row. | FOOD-11 | P0 |
| 32 | `lib/features/admin/food_catalog/presentation/food_item_form_sheet.dart` | Create or edit an item; group chosen through the picker. | FOOD-01, FOOD-02, FOOD-03 | P0 |
| 33 | `lib/features/admin/food_catalog/presentation/nutrient_values_panel.dart` | Values grouped by food state, with the quality marker and provenance. | FOOD-04, FOOD-05 | P0 |
| 34 | `lib/features/admin/food_catalog/presentation/nutrient_value_form_sheet.dart` | Add or edit a value: nutrient, state, amount, unit, basis, status, note, release. | FOOD-04, FOOD-05 | P0 |
| 35 | `lib/features/admin/food_catalog/presentation/portions_panel.dart` | Portions with the default marked and gram equivalent shown. | FOOD-06 | P0 |
| 36 | `lib/features/admin/food_catalog/presentation/portion_form_sheet.dart` | Add or edit a portion; requires a release to document the gram equivalent. | FOOD-06 | P0 |
| 37 | `lib/features/admin/food_catalog/presentation/food_allergens_panel.dart` | Allergen links; states plainly that no link means unknown, not free-from. | FOOD-07 | P0 |
| 38 | `lib/features/admin/food_catalog/presentation/food_allergen_form_sheet.dart` | Add or edit a link; source and release are mandatory for a positive claim. | FOOD-07 | P0 |
| 39 | `lib/features/admin/food_catalog/presentation/duplicates_screen.dart` | Candidates with reasons; open both items; no merge action. | FOOD-08 | P1 |
| 40 | `lib/features/admin/food_catalog/presentation/completeness_screen.dart` | Queue of items with gaps and their effect. | FOOD-09 | P1 |
| 41 | `lib/features/admin/food_catalog/presentation/food_item_detail_controller.dart` | Detail state on `LoadFoodItemDetail`; activation commands. | FOOD-11, FOOD-02 | P0 |
| 42 | `lib/features/admin/food_catalog/presentation/food_nutrient_values_controller.dart` | List and CRUD of values for one item. | FOOD-04 | P0 |
| 43 | `lib/features/admin/food_catalog/presentation/food_portions_controller.dart` | List, CRUD and set-default for portions. | FOOD-06 | P0 |
| 44 | `lib/features/admin/food_catalog/presentation/food_allergens_controller.dart` | List and CRUD of allergen links. | FOOD-07 | P0 |
| 45 | `lib/features/admin/food_catalog/presentation/duplicates_controller.dart` | Duplicate candidate list. | FOOD-08 | P1 |
| 46 | `lib/features/admin/food_catalog/presentation/completeness_controller.dart` | Completeness queue. | FOOD-09 | P1 |
| 47 | `lib/features/admin/food_catalog/presentation/food_catalog_module.dart` | Module registration and routes. | FOOD-01 to FOOD-11 | P0 |

### 7. Dishes and recipes (features/admin/recipes)

The 24 routes of `staff/recipes.php`: dishes, recipe versions, ingredients, nutrition and allergen preview, completeness, review. An approved recipe is never edited; a change creates the next version.

*39 files (P0 0, P1 39, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/recipes/domain/dish.dart` | Conceptual dish with code, names, category, description, active flag. | REC-01 | P1 |
| 2 | `lib/features/admin/recipes/domain/recipe.dart` | Recipe version: dish, version number, servings, yield weight, method, times, steps, review status, active flag. | REC-02, REC-08 | P1 |
| 3 | `lib/features/admin/recipes/domain/recipe_ingredient.dart` | Ingredient with food item, quantity, unit, grams, food state, note, order and conversion status. | REC-03, REC-04 | P1 |
| 4 | `lib/features/admin/recipes/domain/recipe_nutrition.dart` | Totals and per-serving values with the calculation basis; unknown values stay unknown. | REC-05, REC-06 | P1 |
| 5 | `lib/features/admin/recipes/domain/recipe_allergen_summary.dart` | Derived allergens with presence type and the coverage gaps; absence of data is not freedom. | REC-07 | P1 |
| 6 | `lib/features/admin/recipes/domain/dish_repository.dart` | Contract: list, get, create, update, deactivate, reactivate. | REC-01 | P1 |
| 7 | `lib/features/admin/recipes/domain/recipe_repository.dart` | Contract: list, get, create, update, deactivate, reactivate, create new version. | REC-02, REC-08 | P1 |
| 8 | `lib/features/admin/recipes/domain/recipe_workflow_repository.dart` | Extends `ReviewableGateway<Recipe>` (validate is the completeness check). | REC-09, REC-10 | P1 |
| 9 | `lib/features/admin/recipes/domain/recipe_ingredient_repository.dart` | Contract: list, get, create, update, delete, reorder. | REC-03 | P1 |
| 10 | `lib/features/admin/recipes/domain/recipe_analysis_repository.dart` | Contract: calculate nutrition, resolve allergens. | REC-05, REC-06, REC-07 | P1 |
| 11 | `lib/features/admin/recipes/application/recipe_editor_rules.dart` | Client pre-checks: servings greater than zero; grams required when no documented conversion exists. | REC-02, REC-04 | P1 |
| 12 | `lib/features/admin/recipes/application/recipe_version_policy.dart` | Editing an approved recipe is intercepted: the user is told a new version will be created, then it is. | REC-08, DAT-04 | P1 |
| 13 | `lib/features/admin/recipes/data/dish_model.dart` | DTO and mapper. | REC-01 | P1 |
| 14 | `lib/features/admin/recipes/data/recipe_model.dart` | DTO and mapper. | REC-02 | P1 |
| 15 | `lib/features/admin/recipes/data/recipe_ingredient_model.dart` | DTO and mapper. | REC-03 | P1 |
| 16 | `lib/features/admin/recipes/data/recipe_nutrition_model.dart` | DTO and mapper; keeps unknown values explicit. | REC-05 | P1 |
| 17 | `lib/features/admin/recipes/data/recipe_allergen_summary_model.dart` | DTO and mapper. | REC-07 | P1 |
| 18 | `lib/features/admin/recipes/data/recipes_remote_data_source.dart` | All 24 routes of `recipes.php`. | REC-01 to REC-10 | P1 |
| 19 | `lib/features/admin/recipes/data/dish_repository_impl.dart` | Implements the contract and maps failures. | REC-01 | P1 |
| 20 | `lib/features/admin/recipes/data/recipe_repository_impl.dart` | Implements the contract and maps failures. | REC-02 | P1 |
| 21 | `lib/features/admin/recipes/data/recipe_workflow_repository_impl.dart` | Implements the workflow contract; maps separation of duties and invalid transition. | REC-09, REC-10, AUTH-09 | P1 |
| 22 | `lib/features/admin/recipes/data/recipe_ingredient_repository_impl.dart` | Implements the contract; maps missing portion conversion. | REC-03, REC-04 | P1 |
| 23 | `lib/features/admin/recipes/data/recipe_analysis_repository_impl.dart` | Implements the contract and maps failures. | REC-05 | P1 |
| 24 | `lib/features/admin/recipes/data/recipes_lookups.dart` | `EntityLookup` providers for dish and recipe pickers. | REC-11 | P1 |
| 25 | `lib/features/admin/recipes/data/recipes_review_queue_provider.dart` | Recipes in review, for the dashboard queue. | REC-10 | P1 |
| 26 | `lib/features/admin/recipes/presentation/dishes_screen.dart` | Paged list of dishes. | REC-01 | P1 |
| 27 | `lib/features/admin/recipes/presentation/dish_form_sheet.dart` | Create or edit a dish. | REC-01 | P1 |
| 28 | `lib/features/admin/recipes/presentation/recipes_screen.dart` | Recipe list filtered by status, dish and active flag. | REC-02 | P1 |
| 29 | `lib/features/admin/recipes/presentation/recipe_detail_screen.dart` | Tabs: ingredients, method, nutrition, allergens, review history. | REC-02 to REC-10 | P1 |
| 30 | `lib/features/admin/recipes/presentation/recipe_form_sheet.dart` | Create or edit the recipe header and method. | REC-02 | P1 |
| 31 | `lib/features/admin/recipes/presentation/recipe_ingredients_panel.dart` | Reorderable ingredient list. | REC-03 | P1 |
| 32 | `lib/features/admin/recipes/presentation/recipe_ingredient_form_sheet.dart` | Add or edit an ingredient; item chosen through the picker. | REC-03, REC-04 | P1 |
| 33 | `lib/features/admin/recipes/presentation/recipe_nutrition_view.dart` | Totals and per-serving values with unknowns shown. | REC-05, REC-06 | P1 |
| 34 | `lib/features/admin/recipes/presentation/recipe_allergens_view.dart` | Derived allergens and gaps. | REC-07 | P1 |
| 35 | `lib/features/admin/recipes/presentation/recipe_version_banner.dart` | Shows the version, whether it is the active one, and the path to the next version. | REC-08 | P1 |
| 36 | `lib/features/admin/recipes/presentation/recipe_detail_controller.dart` | Detail state; submit and review through the shared use cases. | REC-09, REC-10 | P1 |
| 37 | `lib/features/admin/recipes/presentation/recipe_ingredients_controller.dart` | Ingredient list, CRUD and reorder. | REC-03 | P1 |
| 38 | `lib/features/admin/recipes/presentation/recipe_analysis_controller.dart` | Calculates nutrition and allergens on demand. | REC-05, REC-07 | P1 |
| 39 | `lib/features/admin/recipes/presentation/recipes_module.dart` | Module registration and routes. | REC-01 to REC-11 | P1 |

### 8. Criteria and guidance (features/admin/standards)

The 18 routes of `staff/criteria.php`: nutrient criteria and indicator criteria, each with CRUD, validation, simulation, submission and review. Applicability conditions are a flat list with all/any; an empty explicit list is rejected. Simulation runs on the server.

*40 files (P0 0, P1 40, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/standards/domain/criterion.dart` | Sealed base: code, type, scope, applicability, text sections, review status, provenance. | STD-02, STD-10 | P1 |
| 2 | `lib/features/admin/standards/domain/nutrient_criterion.dart` | Nutrient subject with intake reference type, value basis and values. | STD-03, STD-04 | P1 |
| 3 | `lib/features/admin/standards/domain/indicator_criterion.dart` | Indicator subject with purpose and threshold or target range. | STD-03, STD-04, STD-08 | P1 |
| 4 | `lib/features/admin/standards/domain/applicability_scope.dart` | Supported scope: age bounds in months, sex, physiological state, and optional disease stage. No separate target group or criterion validity dates. | STD-03, STD-05 | P1 |
| 5 | `lib/features/admin/standards/domain/applicability_conditions.dart` | Nutrient criteria only: optional flat health-indicator predicates with all/any. Null means no extra indicator predicates, not universal applicability. Indicator criteria evaluate their selected indicator directly. | STD-06 | P1 |
| 6 | `lib/features/admin/standards/domain/criterion_values.dart` | Minimum, target, maximum and upper limit as distinct fields, with unit, basis and period. | STD-04 | P1 |
| 7 | `lib/features/admin/standards/domain/criterion_simulation_result.dart` | Per-condition truth value, aggregated result and any conflict. | STD-15, STD-12, STD-13 | P1 |
| 8 | `lib/features/admin/standards/domain/intake_reference_type.dart` | Scientific type of an intake reference (not collapsed into a generic target). | STD-04 | P1 |
| 9 | `lib/features/admin/standards/domain/relationship_type.dart` | Scientific relationship: adequacy, limit, modification, monitoring. | STD-08 | P1 |
| 10 | `lib/features/admin/standards/domain/value_basis.dart` | Basis of a criterion value. | STD-04 | P1 |
| 11 | `lib/features/admin/standards/domain/evidence_grade.dart` | Evidence grade. | STD-09 | P1 |
| 12 | `lib/features/admin/standards/domain/indicator_purpose.dart` | Diagnosis, classification, follow-up, target range. | STD-08 | P1 |
| 13 | `lib/features/admin/standards/domain/conditions_match.dart` | all or any. | STD-06 | P1 |
| 14 | `lib/features/admin/standards/domain/truth_value.dart` | Met, not met, unknown. | STD-12 | P1 |
| 15 | `lib/features/admin/standards/domain/criterion_repository.dart` | Generic contract: list, get, create, update, delete, validate, simulate; extends `ReviewableGateway<T>`. | STD-02, STD-07, STD-10, STD-15 | P1 |
| 16 | `lib/features/admin/standards/application/applicability_rules.dart` | Client pre-checks for nutrient criteria: supported flat health-indicator predicates only, empty list rejected; null is not treated as proof of universal applicability. | STD-06, STD-07 | P1 |
| 17 | `lib/features/admin/standards/application/criterion_form_rules.dart` | Client pre-checks: values consistent, unit and basis present, age bounds ordered, and sex consistent with physiological state. Criterion validity dates are not stored. | STD-04, STD-05, STD-07 | P1 |
| 18 | `lib/features/admin/standards/application/simulation_profile_presets.dart` | Preset virtual profiles for boundary ages, missing data, empty lists, multiple conditions and all/any. | STD-15 | P1 |
| 19 | `lib/features/admin/standards/data/nutrient_criterion_model.dart` | DTO and mapper. | STD-04 | P1 |
| 20 | `lib/features/admin/standards/data/indicator_criterion_model.dart` | DTO and mapper. | STD-04 | P1 |
| 21 | `lib/features/admin/standards/data/applicability_conditions_model.dart` | DTO and mapper for the flat condition list. | STD-06 | P1 |
| 22 | `lib/features/admin/standards/data/criterion_simulation_model.dart` | DTO and mapper. | STD-15 | P1 |
| 23 | `lib/features/admin/standards/data/criteria_remote_data_source.dart` | All 18 routes of `criteria.php`. | STD-02 to STD-10, STD-15 | P1 |
| 24 | `lib/features/admin/standards/data/nutrient_criterion_repository_impl.dart` | Implements the contract for nutrient criteria. | STD-02 | P1 |
| 25 | `lib/features/admin/standards/data/indicator_criterion_repository_impl.dart` | Implements the contract for indicator criteria. | STD-02 | P1 |
| 26 | `lib/features/admin/standards/data/standards_review_queue_provider.dart` | Criteria in review, for the dashboard queue. | STD-10 | P1 |
| 27 | `lib/features/admin/standards/presentation/criteria_screen.dart` | Tabs for the two kinds; filters by status, nutrient or indicator, and condition only through an associated disease stage. | STD-02, STD-03 | P1 |
| 28 | `lib/features/admin/standards/presentation/nutrient_criterion_detail_screen.dart` | Detail with review stepper, history and simulation. | STD-10, STD-15 | P1 |
| 29 | `lib/features/admin/standards/presentation/indicator_criterion_detail_screen.dart` | Detail with review stepper, history and simulation. | STD-10, STD-15 | P1 |
| 30 | `lib/features/admin/standards/presentation/nutrient_criterion_form_screen.dart` | Full-screen sectioned form. | STD-02 to STD-09 | P1 |
| 31 | `lib/features/admin/standards/presentation/indicator_criterion_form_screen.dart` | Full-screen sectioned form. | STD-02 to STD-09 | P1 |
| 32 | `lib/features/admin/standards/presentation/applicability_scope_editor.dart` | Inputs for age bounds, sex, physiological state, and optional disease stage; no target-group or per-criterion validity-date fields. | STD-03, STD-05 | P1 |
| 33 | `lib/features/admin/standards/presentation/applicability_conditions_editor.dart` | Nutrient-only flat list of health-indicator predicates with all/any; indicator criteria use their selected indicator directly. | STD-06 | P1 |
| 34 | `lib/features/admin/standards/presentation/criterion_values_editor.dart` | The distinct value fields with unit, basis and period. | STD-04 | P1 |
| 35 | `lib/features/admin/standards/presentation/criterion_text_sections_editor.dart` | Recommendation, exceptions, warnings, rationale, interpretation, evidence grade, source location. | STD-09 | P1 |
| 36 | `lib/features/admin/standards/presentation/criterion_simulation_panel.dart` | Pick or build a virtual profile, run, and see each condition's result. | STD-15 | P1 |
| 37 | `lib/features/admin/standards/presentation/criterion_detail_controller.dart` | Detail state; validate, submit and review through the shared use cases. | STD-07, STD-10 | P1 |
| 38 | `lib/features/admin/standards/presentation/criterion_form_controller.dart` | Form state for both kinds. | STD-02 to STD-09 | P1 |
| 39 | `lib/features/admin/standards/presentation/criterion_simulation_controller.dart` | Simulation state. | STD-15 | P1 |
| 40 | `lib/features/admin/standards/presentation/standards_module.dart` | Module registration and routes. | STD-01 to STD-15 | P1 |

### 9. Team accounts (features/admin/team)

The 7 routes of `staff/team.php`. System admin only. One role per account; no nutritionist role (AUTH-12).

*14 files (P0 0, P1 14, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/team/domain/team_account.dart` | Team member with contact, role, status and timestamps. | AUTH-06, AUTH-07 | P1 |
| 2 | `lib/features/admin/team/domain/team_repository.dart` | Contract: list, get, create, assign role, suspend, reactivate, close. | AUTH-06, AUTH-07 | P1 |
| 3 | `lib/features/admin/team/application/team_account_rules.dart` | Client hints: three staff roles only, one role per account, no suspend or close on one's own row. | AUTH-06, AUTH-07, AUTH-12 | P1 |
| 4 | `lib/features/admin/team/data/team_account_model.dart` | DTO and mapper. | AUTH-06 | P1 |
| 5 | `lib/features/admin/team/data/team_remote_data_source.dart` | All 7 routes of `team.php`. | AUTH-06, AUTH-07 | P1 |
| 6 | `lib/features/admin/team/data/team_repository_impl.dart` | Implements the contract and maps failures. | AUTH-06, AUTH-07 | P1 |
| 7 | `lib/features/admin/team/data/team_lookups.dart` | `EntityLookup` provider for staff accounts (audit actor filter). | AUD-05 | P1 |
| 8 | `lib/features/admin/team/presentation/team_screen.dart` | Paged list with role and status filters. | AUTH-06 | P1 |
| 9 | `lib/features/admin/team/presentation/team_account_detail_screen.dart` | Account detail and lifecycle actions. | AUTH-06, AUTH-07 | P1 |
| 10 | `lib/features/admin/team/presentation/team_account_form_sheet.dart` | Create an account and assign its role. | AUTH-06 | P1 |
| 11 | `lib/features/admin/team/presentation/role_assignment_sheet.dart` | Change the role of an account. | AUTH-06 | P1 |
| 12 | `lib/features/admin/team/presentation/account_lifecycle_actions.dart` | Suspend, reactivate, close, each with confirmation and a statement of the retention policy. | AUTH-07 | P1 |
| 13 | `lib/features/admin/team/presentation/team_account_controller.dart` | Detail and command state. | AUTH-07 | P1 |
| 14 | `lib/features/admin/team/presentation/team_module.dart` | Module registration and routes. | AUTH-06 | P1 |

### 10. Dashboard and review queue (features/admin/dashboard)

Dashboard and data quality routes of `staff/administration.php` (2 planned routes). The proposed inventory has no dedicated review-queue route: the plan composes it from the `ReviewQueueProvider` contract (open decision 3), pending confirmation against the implemented API.

*15 files (P0 0, P1 15, P2 0)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/dashboard/domain/admin_dashboard.dart` | Counts of items, recipes, criteria, releases by status, pending reviews, users. | ADM-01 | P1 |
| 2 | `lib/features/admin/dashboard/domain/data_quality_indicators.dart` | Completeness of values and portions, source coverage, unreviewed records. | ADM-02, FOOD-09 | P1 |
| 3 | `lib/features/admin/dashboard/domain/dashboard_repository.dart` | Contract: dashboard, data quality indicators. | ADM-01, ADM-02 | P1 |
| 4 | `lib/features/admin/dashboard/application/review_queue_aggregator.dart` | Merges all registered providers, oldest first; one provider failing shows which module failed instead of an empty queue. | REL-07, REC-10, STD-10 | P1 |
| 5 | `lib/features/admin/dashboard/data/admin_dashboard_model.dart` | DTO and mapper. | ADM-01 | P1 |
| 6 | `lib/features/admin/dashboard/data/data_quality_indicators_model.dart` | DTO and mapper. | ADM-02 | P1 |
| 7 | `lib/features/admin/dashboard/data/dashboard_remote_data_source.dart` | The 2 dashboard routes. | ADM-01, ADM-02 | P1 |
| 8 | `lib/features/admin/dashboard/data/dashboard_repository_impl.dart` | Implements the contract and maps failures. | ADM-01 | P1 |
| 9 | `lib/features/admin/dashboard/presentation/dashboard_screen.dart` | System admin landing: key figures, quality indicators, pending reviews. | ADM-01, ADM-02 | P1 |
| 10 | `lib/features/admin/dashboard/presentation/metric_tile.dart` | One figure with label and trend; links to the matching list. | ADM-01 | P1 |
| 11 | `lib/features/admin/dashboard/presentation/quality_indicator_card.dart` | One quality indicator with its meaning and the records behind it. | ADM-02 | P1 |
| 12 | `lib/features/admin/dashboard/presentation/review_queue_screen.dart` | Reviewer landing: everything awaiting review, across modules. | REL-07, REC-10, STD-10 | P1 |
| 13 | `lib/features/admin/dashboard/presentation/dashboard_controller.dart` | Dashboard state. | ADM-01 | P1 |
| 14 | `lib/features/admin/dashboard/presentation/review_queue_controller.dart` | Queue state on the aggregator. | REL-07 | P1 |
| 15 | `lib/features/admin/dashboard/presentation/dashboard_module.dart` | Module registration and routes. | ADM-01 | P1 |

### 11. Settings, backups and reference export (features/admin/system)

Settings, backup and reference-data export routes of `staff/administration.php` (5 planned routes). The proposed backend tree keeps restore console-only; the app never offers it unless the implemented API changes that boundary.

*23 files (P0 0, P1 19, P2 4)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/system/domain/system_setting.dart` | Setting with key, typed value, allowed range and description. | ADM-03 | P1 |
| 2 | `lib/features/admin/system/domain/backup_run.dart` | Backup run: status, requester, times, size. | ADM-04, NFR-REL-01 | P1 |
| 3 | `lib/features/admin/system/domain/setting_key.dart` | Allowed setting keys (default language, allowed units, validation limits). | ADM-03 | P1 |
| 4 | `lib/features/admin/system/domain/backup_status.dart` | Requested, running, completed, failed. | ADM-04 | P1 |
| 5 | `lib/features/admin/system/domain/system_settings_repository.dart` | Contract: list, update. | ADM-03 | P1 |
| 6 | `lib/features/admin/system/domain/backup_repository.dart` | Contract: list, request. No restore. | ADM-04, NFR-REL-01 | P1 |
| 7 | `lib/features/admin/system/domain/reference_export_repository.dart` | Contract: export reference data with source and release preserved. | ADM-05 | P2 |
| 8 | `lib/features/admin/system/application/setting_value_codec.dart` | Typed parse and validate per `SettingKey`, so each setting gets the right editor. | ADM-03 | P1 |
| 9 | `lib/features/admin/system/application/request_backup.dart` | Requests a backup and follows its status only through a backend-declared status/list operation. | ADM-04, NFR-PER-03 | P1 |
| 10 | `lib/features/admin/system/data/system_setting_model.dart` | DTO and mapper. | ADM-03 | P1 |
| 11 | `lib/features/admin/system/data/backup_run_model.dart` | DTO and mapper. | ADM-04 | P1 |
| 12 | `lib/features/admin/system/data/system_remote_data_source.dart` | Settings, backups and reference export routes. | ADM-03, ADM-04, ADM-05 | P1 |
| 13 | `lib/features/admin/system/data/system_settings_repository_impl.dart` | Implements the contract and maps failures. | ADM-03 | P1 |
| 14 | `lib/features/admin/system/data/backup_repository_impl.dart` | Implements the contract and maps failures. | ADM-04 | P1 |
| 15 | `lib/features/admin/system/data/reference_export_repository_impl.dart` | Implements the contract; saves through `SafeFileWriter`. | ADM-05 | P2 |
| 16 | `lib/features/admin/system/presentation/system_settings_screen.dart` | Settings list with a typed editor per setting. | ADM-03 | P1 |
| 17 | `lib/features/admin/system/presentation/setting_editor_tile.dart` | Editor chosen by `SettingKey`. | ADM-03 | P1 |
| 18 | `lib/features/admin/system/presentation/backups_screen.dart` | Backup history, request button, and a note that restore is performed by operations. | ADM-04, NFR-REL-01 | P1 |
| 19 | `lib/features/admin/system/presentation/reference_export_sheet.dart` | Choose format and scope, then export. | ADM-05 | P2 |
| 20 | `lib/features/admin/system/presentation/system_settings_controller.dart` | Settings state. | ADM-03 | P1 |
| 21 | `lib/features/admin/system/presentation/backups_controller.dart` | Backup list and request state. | ADM-04 | P1 |
| 22 | `lib/features/admin/system/presentation/reference_export_controller.dart` | Export state. | ADM-05 | P2 |
| 23 | `lib/features/admin/system/presentation/system_module.dart` | Module registration and routes. | ADM-03 | P1 |

### 12. Platform evaluation (features/admin/evaluation)

Evaluation routes of `staff/administration.php` (6 routes). Plan quality review shows member plans, so those screens are not cached and use the sensitive-content guard.

*32 files (P0 0, P1 27, P2 5)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `lib/features/admin/evaluation/domain/calculation_evaluation_result.dart` | Cases with tolerance, unit, state, basis, pass or fail, deviation, algorithm version. | EVL-01, CAL-10 | P1 |
| 2 | `lib/features/admin/evaluation/domain/criteria_evaluation_result.dart` | Cases covering applicability, missing values, limits and conflicts. | EVL-02 | P1 |
| 3 | `lib/features/admin/evaluation/domain/plan_quality_candidate.dart` | A generated plan offered for review. | EVL-03 | P1 |
| 4 | `lib/features/admin/evaluation/domain/plan_quality_review.dart` | Reviewer's scores and notes against the declared criteria. | EVL-03 | P1 |
| 5 | `lib/features/admin/evaluation/domain/evaluation_report.dart` | Calculation accuracy, data completeness, criteria correctness, plan suitability, performance and sync efficiency. | EVL-05 | P1 |
| 6 | `lib/features/admin/evaluation/domain/usability_feedback.dart` | Member feedback entry (list only). | EVL-04 | P2 |
| 7 | `lib/features/admin/evaluation/domain/evaluation_repository.dart` | Contract: run calculation evaluation, run criteria evaluation, issue report. | EVL-01, EVL-02, EVL-05 | P1 |
| 8 | `lib/features/admin/evaluation/domain/plan_quality_review_repository.dart` | Contract: list candidates, record a review. | EVL-03 | P1 |
| 9 | `lib/features/admin/evaluation/domain/usability_feedback_repository.dart` | Contract: list. | EVL-04 | P2 |
| 10 | `lib/features/admin/evaluation/application/quality_review_rubric.dart` | The declared criteria (allergy safety, compliance, variety, practicability) and their scales. | EVL-03 | P1 |
| 11 | `lib/features/admin/evaluation/application/run_evaluation.dart` | Starts an evaluation and follows its status only through a backend-declared job resource; otherwise handles the synchronous response. | EVL-01, EVL-02, NFR-PER-03 | P1 |
| 12 | `lib/features/admin/evaluation/data/calculation_evaluation_model.dart` | DTO and mapper. | EVL-01 | P1 |
| 13 | `lib/features/admin/evaluation/data/criteria_evaluation_model.dart` | DTO and mapper. | EVL-02 | P1 |
| 14 | `lib/features/admin/evaluation/data/plan_quality_candidate_model.dart` | DTO and mapper. | EVL-03 | P1 |
| 15 | `lib/features/admin/evaluation/data/plan_quality_review_model.dart` | DTO and mapper. | EVL-03 | P1 |
| 16 | `lib/features/admin/evaluation/data/evaluation_report_model.dart` | DTO and mapper. | EVL-05 | P1 |
| 17 | `lib/features/admin/evaluation/data/usability_feedback_model.dart` | DTO and mapper. | EVL-04 | P2 |
| 18 | `lib/features/admin/evaluation/data/evaluation_remote_data_source.dart` | The 6 evaluation routes. | EVL-01 to EVL-05 | P1 |
| 19 | `lib/features/admin/evaluation/data/evaluation_repository_impl.dart` | Implements the contract and maps failures. | EVL-01, EVL-02, EVL-05 | P1 |
| 20 | `lib/features/admin/evaluation/data/plan_quality_review_repository_impl.dart` | Implements the contract and maps failures. | EVL-03 | P1 |
| 21 | `lib/features/admin/evaluation/data/usability_feedback_repository_impl.dart` | Implements the contract and maps failures. | EVL-04 | P2 |
| 22 | `lib/features/admin/evaluation/presentation/evaluation_hub_screen.dart` | Tabs: calculation, criteria, plan quality, report. | EVL-01 to EVL-05 | P1 |
| 23 | `lib/features/admin/evaluation/presentation/evaluation_run_card.dart` | Run button, job progress and last result. | EVL-01, EVL-02 | P1 |
| 24 | `lib/features/admin/evaluation/presentation/evaluation_case_table.dart` | Case results with tolerance, unit and deviation. | EVL-01, EVL-02 | P1 |
| 25 | `lib/features/admin/evaluation/presentation/plan_quality_review_screen.dart` | Candidate list and the selected plan, under the sensitive-content guard. | EVL-03, NFR-SEC-04 | P1 |
| 26 | `lib/features/admin/evaluation/presentation/plan_quality_review_form.dart` | Scores and notes per rubric criterion. | EVL-03 | P1 |
| 27 | `lib/features/admin/evaluation/presentation/evaluation_report_screen.dart` | Issue and view the evaluation report. | EVL-05 | P1 |
| 28 | `lib/features/admin/evaluation/presentation/usability_feedback_screen.dart` | Read-only feedback list. | EVL-04 | P2 |
| 29 | `lib/features/admin/evaluation/presentation/evaluation_controller.dart` | Run and result state for both evaluation kinds. | EVL-01, EVL-02 | P1 |
| 30 | `lib/features/admin/evaluation/presentation/plan_quality_review_controller.dart` | Candidate and review state; nothing persisted on the device. | EVL-03, NFR-SEC-04 | P1 |
| 31 | `lib/features/admin/evaluation/presentation/evaluation_report_controller.dart` | Report state. | EVL-05 | P1 |
| 32 | `lib/features/admin/evaluation/presentation/evaluation_module.dart` | Module registration and routes. | EVL-01 | P1 |

### T. Tests and fixtures

Mirrors `lib`. Contract and architecture tests turn API drift and boundary violations into build failures; there is no local admin database, so there are no migration tests.

*83 files (P0 58, P1 24, P2 1)*

| # | File | Function in the system | Requirement | Priority |
|---|---|---|---|---|
| 1 | `test/support/fake_api_consumer.dart` | Scripted `ApiConsumer` that records calls and returns canned bodies or throws `ApiException`; used by every data source test. | NFR-MNT-03 | P0 |
| 2 | `test/support/fake_session_manager.dart` | Session with a chosen role and permission set, plus helpers to expire it. | AUTH-08 | P0 |
| 3 | `test/support/fake_connectivity.dart` | Switchable online/offline `ConnectivityChecker`. | NFR-REL-02 | P0 |
| 4 | `test/support/admin_fixtures.dart` | Builders for releases, sources, food items, recipes, criteria, findings and failures. | NFR-MNT-03 | P0 |
| 5 | `test/fixtures/openapi.yaml` | Copy of `backend/docs/api/openapi.yaml`, written by `tool/sync_openapi.sh` from the backend root supplied to the script. | NFR-MNT-02 | P0 |
| 6 | `test/contract/staff_endpoints_contract_test.dart` | Every path and verb in `core/api/endpoints` exists in OpenAPI, and every staff route in OpenAPI is used by exactly one data source method. | NFR-MNT-02 | P0 |
| 7 | `test/contract/api_enum_parity_test.dart` | Every client enum has exactly the values of the OpenAPI enum it mirrors. | NFR-MNT-02 | P0 |
| 8 | `test/contract/api_error_code_parity_test.dart` | `ApiErrorCode` matches the server catalogue and every code has a localized message. | NFR-USE-03 | P0 |
| 9 | `test/architecture/admin_layering_test.dart` | Scans imports: no module imports another module; Domain imports only pure-Dart domain code and no core/framework code; presentation never imports data; `core/api` imports only session ports, `core/session` never imports `core/api`, and `core/platform`/`core/network` import nothing of the app. | NFR-MNT-01 | P0 |
| 10 | `test/config/localization_parity_test.dart` | Every key exists in both Arabic and English, in the two dictionaries. | NFR-USE-01 | P0 |
| 11 | `test/config/display_preferences_controller_test.dart` | Default language rule, persistence across restarts, and no effect on stored values. | NFR-USE-01 | P1 |
| 12 | `test/core/api/dio_consumer_test.dart` | Returns bodies for each verb and maps every `DioException` kind to the right `ApiException`. | NFR-MNT-03 | P0 |
| 13 | `test/core/api/interceptor_order_test.dart` | The documented interceptor order is the actual order. | AUTH-10 | P0 |
| 14 | `test/core/api/auth_interceptor_test.dart` | Attaches the token to protected paths and skips the public set. | AUTH-03 | P0 |
| 15 | `test/core/api/session_expiry_interceptor_test.dart` | A 401 on an authenticated call notifies once and never retries. | AUTH-10 | P0 |
| 16 | `test/core/api/api_error_envelope_test.dart` | Parses codes, field errors and request id; tolerates malformed bodies. | NFR-USE-03 | P0 |
| 17 | `test/core/api/api_envelope_test.dart` | Unwraps data, pages and links; rejects malformed roots. | NFR-PER-02 | P0 |
| 18 | `test/core/session/session_manager_test.dart` | State transitions and stream behaviour. | AUTH-10 | P0 |
| 19 | `test/core/session/session_token_store_test.dart` | Token never appears in logs, errors or session objects. | NFR-SEC-05 | P0 |
| 20 | `test/core/session/session_restorer_test.dart` | Valid, invalid and offline restores. | NFR-REL-02 | P0 |
| 21 | `test/core/session/role_permission_matrix_test.dart` | Matrix agrees with the requirement actor table; no nutritionist role exists. | AUTH-08, AUTH-12 | P0 |
| 22 | `test/core/platform/safe_file_writer_test.dart` | Temporary file then move; unsafe names sanitised; no silent overwrite. | AUD-06 | P2 |
| 23 | `test/core/admin/failure_mapper_test.dart` | Each server error maps to its failure, including separation of duties and release not editable. | AUTH-09, DAT-04 | P0 |
| 24 | `test/core/admin/command_runner_test.dart` | Offline short-circuit, failure mapping, intent handling. | NFR-REL-03 | P0 |
| 25 | `test/core/admin/command_intent_test.dart` | The key is reused on retry and renewed after a terminal outcome. | NFR-REL-03 | P0 |
| 26 | `test/core/admin/job_poller_test.dart` | Back-off, cancel, terminal states, resume. | NFR-PER-03 | P0 |
| 27 | `test/domain/shared/localized_name_test.dart` | Arabic required, English fallback, stored value untouched. | REF-08, NFR-USE-01 | P0 |
| 28 | `test/core/admin/lookup_registry_test.dart` | Every `LookupKind` has exactly one provider after DI wiring. | NFR-MNT-01 | P0 |
| 29 | `test/core/admin/admin_target_test.dart` | Audit entity types resolve to targets; unknown types fall back safely. | AUD-05 | P0 |
| 30 | `test/domain/shared/review_lifecycle_test.dart` | Allowed actions per status, role and author hint. | REC-10, AUTH-09 | P0 |
| 31 | `test/domain/shared/submit_for_review_test.dart` | Blocking findings stop submission; warnings do not. | REL-06, REC-09 | P0 |
| 32 | `test/domain/shared/record_review_decision_test.dart` | Comment rule, gateway result handling and separation-of-duties refusal. Idempotency is covered by command tests when the backend contract supports it. | REL-07, AUTH-09 | P0 |
| 33 | `test/shared/admin/paged_list_cubit_test.dart` | Debounce, stale cancel, previous items kept on failure. | NFR-PER-02 | P0 |
| 34 | `test/shared/admin/entity_form_cubit_test.dart` | Client rules, server field errors, double-submit protection. | NFR-USE-03 | P0 |
| 35 | `test/shared/admin/server_field_errors_test.dart` | 422 mapping onto field keys. | NFR-USE-03 | P0 |
| 36 | `test/shared/admin/permission_gate_test.dart` | Hidden or disabled with reason by permission. | AUTH-08 | P0 |
| 37 | `test/shared/admin/bilingual_name_field_test.dart` | RTL and LTR, required Arabic. | REF-08, NFR-USE-01 | P0 |
| 38 | `test/shared/admin/review_decision_sheet_test.dart` | Comment required for reject and return. | REL-07 | P0 |
| 39 | `test/app/admin_route_guard_test.dart` | Signed out, forbidden, update required, and open-redirect protection on the return path. | AUTH-03, AUTH-08, MOB-10 | P0 |
| 40 | `test/app/bootstrap_test.dart` | An invalid configuration shows only the startup error screen and builds no module; the session is restored before the first frame. | NFR-SEC-01, AUTH-10 | P0 |
| 41 | `test/app/admin_app_test.dart` | Signed-out start lands on sign-in; an expired session returns to sign-in and then to the same route; Arabic renders right-to-left; the loading view shows while the session restores. | AUTH-03, NFR-USE-01 | P0 |
| 42 | `test/features/admin/auth/sign_in_staff_test.dart` | Member role rejected and token revoked; staff role establishes the session. | AUTH-03, AUTH-12 | P0 |
| 43 | `test/features/admin/auth/auth_remote_data_source_test.dart` | Request shapes and malformed responses. | AUTH-03 | P0 |
| 44 | `test/features/admin/auth/login_controller_test.dart` | Loading, failure and success states. | AUTH-03 | P0 |
| 45 | `test/features/admin/auth/client_compatibility_checker_test.dart` | Update-required blocks commands. | MOB-10 | P0 |
| 46 | `test/features/admin/reference_data/reference_data_remote_data_source_test.dart` | All 25 calls, paths and bodies. | REF-01 to REF-04 | P0 |
| 47 | `test/features/admin/reference_data/food_group_tree_builder_test.dart` | Tree building and cycle pre-check. | REF-03 | P0 |
| 48 | `test/features/admin/reference_data/reference_data_form_rules_test.dart` | Dimension and name rules. | REF-01, REF-08 | P0 |
| 49 | `test/features/admin/reference_data/reference_data_hub_screen_test.dart` | Tabs, deactivate and reactivate, RTL. | REF-07 | P0 |
| 50 | `test/features/admin/medical_content/medical_content_remote_data_source_test.dart` | All 16 calls. | REF-05, REF-06 | P0 |
| 51 | `test/features/admin/medical_content/medical_form_rules_test.dart` | Name, unit and stage rules. | REF-06, STD-03 | P1 |
| 52 | `test/features/admin/governance/release_lifecycle_test.dart` | Allowed actions for every status and role. | REL-06 to REL-10 | P0 |
| 53 | `test/features/admin/governance/publish_release_test.dart` | Backend-declared idempotent retry, not-publishable findings, atomic outcome. | REL-08, NFR-REL-03 | P0 |
| 54 | `test/features/admin/governance/import_release_batch_test.dart` | Progress, resume after timeout, failure report. | REL-04, NFR-PER-03 | P0 |
| 55 | `test/features/admin/governance/release_issue_grouping_test.dart` | Grouping and ordering of findings. | REL-05 | P0 |
| 56 | `test/features/admin/governance/compare_releases_test.dart` | Different sources refused. | REL-11 | P1 |
| 57 | `test/features/admin/governance/governance_remote_data_source_test.dart` | All 20 calls. | REL-01 to REL-12 | P0 |
| 58 | `test/features/admin/governance/release_detail_screen_test.dart` | Published release shows no edit controls; Arabic RTL and English LTR, light and dark goldens. | DAT-04, NFR-USE-01 | P0 |
| 59 | `test/features/admin/audit/audit_repository_test.dart` | Contract exposes no write method; filters map to query parameters. | DAT-05, AUD-05 | P1 |
| 60 | `test/features/admin/audit/audit_log_screen_test.dart` | Paging, filters, entity navigation. | AUD-05 | P1 |
| 61 | `test/features/admin/food_catalog/load_food_item_detail_test.dart` | Partial failure keeps the other sections. | FOOD-11 | P0 |
| 62 | `test/features/admin/food_catalog/food_form_rules_test.dart` | Edible percentage, basis, single default portion. | FOOD-01, FOOD-06 | P0 |
| 63 | `test/features/admin/food_catalog/provenance_policy_test.dart` | Missing source or release flagged. | FOOD-07 | P1 |
| 64 | `test/features/admin/food_catalog/completeness_summarizer_test.dart` | Gap kinds and effect text. | FOOD-09 | P1 |
| 65 | `test/features/admin/food_catalog/food_catalog_remote_data_source_test.dart` | All 24 calls. | FOOD-01 to FOOD-09 | P0 |
| 66 | `test/features/admin/food_catalog/food_item_detail_screen_test.dart` | Zero versus unknown rendering; allergen absence reads as unknown. | FOOD-05, FOOD-07, NFR-USE-04 | P0 |
| 67 | `test/features/admin/recipes/recipe_editor_rules_test.dart` | Servings and grams rules. | REC-02, REC-04 | P1 |
| 68 | `test/features/admin/recipes/recipe_version_policy_test.dart` | Editing an approved recipe creates a new version. | REC-08 | P1 |
| 69 | `test/features/admin/recipes/recipes_remote_data_source_test.dart` | All 24 calls. | REC-01 to REC-10 | P1 |
| 70 | `test/features/admin/recipes/recipe_detail_screen_test.dart` | Unknown values shown; review actions follow the lifecycle. | REC-05, REC-10 | P1 |
| 71 | `test/features/admin/standards/applicability_rules_test.dart` | Empty list rejected, null needs explicit general scope. | STD-06 | P1 |
| 72 | `test/features/admin/standards/criterion_form_rules_test.dart` | Value consistency, age-bound order, and sex/physiological-state consistency. | STD-04, STD-05 | P1 |
| 73 | `test/features/admin/standards/criteria_remote_data_source_test.dart` | All 18 calls. | STD-02 to STD-15 | P1 |
| 74 | `test/features/admin/standards/criterion_form_controller_test.dart` | Both kinds, server field errors. | STD-02 | P1 |
| 75 | `test/features/admin/standards/criterion_simulation_panel_test.dart` | Presets and unknown results displayed. | STD-15 | P1 |
| 76 | `test/features/admin/team/team_account_rules_test.dart` | Three roles only; own row protected. | AUTH-06, AUTH-12 | P1 |
| 77 | `test/features/admin/team/team_remote_data_source_test.dart` | All 7 calls. | AUTH-06, AUTH-07 | P1 |
| 78 | `test/features/admin/dashboard/review_queue_aggregator_test.dart` | Merge order and partial failure. | REL-07 | P1 |
| 79 | `test/features/admin/dashboard/dashboard_controller_test.dart` | Loading, failure, success. | ADM-01 | P1 |
| 80 | `test/features/admin/system/setting_value_codec_test.dart` | Typed parse and validation per key. | ADM-03 | P1 |
| 81 | `test/features/admin/system/request_backup_test.dart` | Request, then follow completion only through a backend-declared status/list operation; no restore path exists. | ADM-04 | P1 |
| 82 | `test/features/admin/evaluation/run_evaluation_test.dart` | Run and follow status only through a backend-declared job resource; otherwise handle the synchronous response. | EVL-01, EVL-02 | P1 |
| 83 | `test/features/admin/evaluation/quality_review_rubric_test.dart` | Scales and required criteria. | EVL-03 | P1 |

## 10. Proposed API coverage: 150 staff routes

The proposed Laravel tree lists 150 staff controller actions across 9 route files. This table maps those planned actions to data-source methods; it does not describe implemented routes. For authentication, measurement units, food groups, and dishes, use the existing backend routes and `backend/docs/api/openapi.yaml` as the contract. For every later slice, validate exact verbs and paths against its implemented routes and OpenAPI additions before finalizing client endpoint methods.

#### `staff/administration.php` (13 routes) to `core/api/endpoints/administration_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| AdminDashboardController | `__invoke` → ShowAdminDashboard | `dashboard_remote_data_source.showAdminDashboard` | dashboard | ADM-01 |
| BackupController | `index` → ListBackups | `system_remote_data_source.listBackups` | system | ADM-04;NFR-REL-01 |
| BackupController | `store` → RequestBackup | `system_remote_data_source.requestBackup` | system | ADM-04;NFR-REL-01 |
| CalculationEvaluationController | `__invoke` → RunCalculationEvaluation | `evaluation_remote_data_source.runCalculationEvaluation` | evaluation | EVL-01;CAL-10 |
| CriteriaEvaluationController | `__invoke` → RunCriteriaEvaluation | `evaluation_remote_data_source.runCriteriaEvaluation` | evaluation | EVL-02;STD-15 |
| DataQualityIndicatorsController | `__invoke` → ShowDataQualityIndicators | `dashboard_remote_data_source.showDataQualityIndicators` | dashboard | ADM-02;FOOD-09 |
| EvaluationReportController | `__invoke` → IssueEvaluationReport | `evaluation_remote_data_source.issueEvaluationReport` | evaluation | EVL-05 |
| PlanQualityReviewController | `index` → ListPlansForQualityReview | `evaluation_remote_data_source.listPlansForQualityReview` | evaluation | EVL-03 |
| PlanQualityReviewController | `store` → RecordPlanQualityReview | `evaluation_remote_data_source.recordPlanQualityReview` | evaluation | EVL-03 |
| ReferenceDataExportController | `__invoke` → ExportReferenceData | `system_remote_data_source.exportReferenceData` | system | ADM-05 (phase 2) |
| SystemSettingController | `index` → ListSystemSettings | `system_remote_data_source.listSystemSettings` | system | ADM-03 |
| SystemSettingController | `update` → UpdateSystemSetting | `system_remote_data_source.updateSystemSetting` | system | ADM-03 |
| UsabilityFeedbackListController | `__invoke` → ListUsabilityFeedback | `evaluation_remote_data_source.listUsabilityFeedback` | evaluation | EVL-04 (phase 2) |

#### `staff/audit.php` (3 routes) to `core/api/endpoints/audit_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| AuditEventController | `index` → ListAuditEvents | `audit_remote_data_source.listAuditEvents` | audit | AUD-05 |
| AuditEventController | `show` → ShowAuditEvent | `audit_remote_data_source.showAuditEvent` | audit | AUD-05 |
| AuditEventExportController | `__invoke` → ExportAuditEvents | `audit_remote_data_source.exportAuditEvents` | audit | AUD-06 (phase 2) |

#### `staff/criteria.php` (18 routes) to `core/api/endpoints/criteria_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| IndicatorCriterionController | `destroy` → DeleteIndicatorCriterion | `criteria_remote_data_source.deleteIndicatorCriterion` | standards | STD-02..06,08,09 |
| IndicatorCriterionController | `index` → ListIndicatorCriteria | `criteria_remote_data_source.listIndicatorCriteria` | standards | STD-02..06,08,09 |
| IndicatorCriterionController | `show` → ShowIndicatorCriterion | `criteria_remote_data_source.showIndicatorCriterion` | standards | STD-02..06,08,09 |
| IndicatorCriterionController | `store` → CreateIndicatorCriterion | `criteria_remote_data_source.createIndicatorCriterion` | standards | STD-02..06,08,09 |
| IndicatorCriterionController | `update` → UpdateIndicatorCriterion | `criteria_remote_data_source.updateIndicatorCriterion` | standards | STD-02..06,08,09 |
| IndicatorCriterionReviewController | `__invoke` → ReviewIndicatorCriterion | `criteria_remote_data_source.reviewIndicatorCriterion` | standards | STD-10;AUD-03;AUTH-09 |
| IndicatorCriterionSimulationController | `__invoke` → SimulateIndicatorCriterion | `criteria_remote_data_source.simulateIndicatorCriterion` | standards | STD-15 |
| IndicatorCriterionSubmissionController | `__invoke` → SubmitIndicatorCriterionForReview | `criteria_remote_data_source.submitIndicatorCriterionForReview` | standards | STD-10 |
| IndicatorCriterionValidationController | `__invoke` → ValidateIndicatorCriterion | `criteria_remote_data_source.validateIndicatorCriterion` | standards | STD-07 |
| NutrientCriterionController | `destroy` → DeleteNutrientCriterion | `criteria_remote_data_source.deleteNutrientCriterion` | standards | STD-02..06,08,09 |
| NutrientCriterionController | `index` → ListNutrientCriteria | `criteria_remote_data_source.listNutrientCriteria` | standards | STD-02..06,08,09 |
| NutrientCriterionController | `show` → ShowNutrientCriterion | `criteria_remote_data_source.showNutrientCriterion` | standards | STD-02..06,08,09 |
| NutrientCriterionController | `store` → CreateNutrientCriterion | `criteria_remote_data_source.createNutrientCriterion` | standards | STD-02..06,08,09 |
| NutrientCriterionController | `update` → UpdateNutrientCriterion | `criteria_remote_data_source.updateNutrientCriterion` | standards | STD-02..06,08,09 |
| NutrientCriterionReviewController | `__invoke` → ReviewNutrientCriterion | `criteria_remote_data_source.reviewNutrientCriterion` | standards | STD-10;AUD-03;AUTH-09 |
| NutrientCriterionSimulationController | `__invoke` → SimulateNutrientCriterion | `criteria_remote_data_source.simulateNutrientCriterion` | standards | STD-15 |
| NutrientCriterionSubmissionController | `__invoke` → SubmitNutrientCriterionForReview | `criteria_remote_data_source.submitNutrientCriterionForReview` | standards | STD-10 |
| NutrientCriterionValidationController | `__invoke` → ValidateNutrientCriterion | `criteria_remote_data_source.validateNutrientCriterion` | standards | STD-07 |

#### `staff/food-catalog.php` (24 routes) to `core/api/endpoints/food_catalog_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| FoodAllergenController | `destroy` → DeleteFoodAllergen | `food_catalog_remote_data_source.deleteFoodAllergen` | food_catalog | FOOD-07 |
| FoodAllergenController | `index` → ListFoodAllergens | `food_catalog_remote_data_source.listFoodAllergens` | food_catalog | FOOD-07 |
| FoodAllergenController | `show` → ShowFoodAllergen | `food_catalog_remote_data_source.showFoodAllergen` | food_catalog | FOOD-07 |
| FoodAllergenController | `store` → CreateFoodAllergen | `food_catalog_remote_data_source.createFoodAllergen` | food_catalog | FOOD-07 |
| FoodAllergenController | `update` → UpdateFoodAllergen | `food_catalog_remote_data_source.updateFoodAllergen` | food_catalog | FOOD-07 |
| FoodItemCompletenessController | `__invoke` → ListFoodItemCompletenessIssues | `food_catalog_remote_data_source.listFoodItemCompletenessIssues` | food_catalog | FOOD-09 |
| FoodItemController | `index` → ListFoodItems | `food_catalog_remote_data_source.listFoodItems` | food_catalog | FOOD-01,02,03,10,11 |
| FoodItemController | `show` → ShowFoodItem | `food_catalog_remote_data_source.showFoodItem` | food_catalog | FOOD-01,02,03,10,11 |
| FoodItemController | `store` → CreateFoodItem | `food_catalog_remote_data_source.createFoodItem` | food_catalog | FOOD-01,02,03,10,11 |
| FoodItemController | `update` → UpdateFoodItem | `food_catalog_remote_data_source.updateFoodItem` | food_catalog | FOOD-01,02,03,10,11 |
| FoodItemDeactivationController | `destroy` → ReactivateFoodItem | `food_catalog_remote_data_source.reactivateFoodItem` | food_catalog | FOOD-01,02,03,10,11;REF-07 |
| FoodItemDeactivationController | `store` → DeactivateFoodItem | `food_catalog_remote_data_source.deactivateFoodItem` | food_catalog | FOOD-01,02,03,10,11;REF-07 |
| FoodItemDuplicatesController | `__invoke` → DetectDuplicateFoodItems | `food_catalog_remote_data_source.detectDuplicateFoodItems` | food_catalog | FOOD-08 |
| FoodNutrientValueController | `destroy` → DeleteFoodNutrientValue | `food_catalog_remote_data_source.deleteFoodNutrientValue` | food_catalog | FOOD-04,05 |
| FoodNutrientValueController | `index` → ListFoodNutrientValues | `food_catalog_remote_data_source.listFoodNutrientValues` | food_catalog | FOOD-04,05 |
| FoodNutrientValueController | `show` → ShowFoodNutrientValue | `food_catalog_remote_data_source.showFoodNutrientValue` | food_catalog | FOOD-04,05 |
| FoodNutrientValueController | `store` → CreateFoodNutrientValue | `food_catalog_remote_data_source.createFoodNutrientValue` | food_catalog | FOOD-04,05 |
| FoodNutrientValueController | `update` → UpdateFoodNutrientValue | `food_catalog_remote_data_source.updateFoodNutrientValue` | food_catalog | FOOD-04,05 |
| FoodPortionController | `destroy` → DeleteFoodPortion | `food_catalog_remote_data_source.deleteFoodPortion` | food_catalog | FOOD-06 |
| FoodPortionController | `index` → ListFoodPortions | `food_catalog_remote_data_source.listFoodPortions` | food_catalog | FOOD-06 |
| FoodPortionController | `show` → ShowFoodPortion | `food_catalog_remote_data_source.showFoodPortion` | food_catalog | FOOD-06 |
| FoodPortionController | `store` → CreateFoodPortion | `food_catalog_remote_data_source.createFoodPortion` | food_catalog | FOOD-06 |
| FoodPortionController | `update` → UpdateFoodPortion | `food_catalog_remote_data_source.updateFoodPortion` | food_catalog | FOOD-06 |
| FoodPortionDefaultController | `__invoke` → SetDefaultFoodPortion | `food_catalog_remote_data_source.setDefaultFoodPortion` | food_catalog | FOOD-06 |

#### `staff/governance.php` (20 routes) to `core/api/endpoints/governance_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| DataReleaseArchiveController | `__invoke` → ArchiveRelease | `governance_remote_data_source.archiveRelease` | governance | REL-10 |
| DataReleaseComparisonController | `__invoke` → CompareReleases | `governance_remote_data_source.compareReleases` | governance | REL-11 |
| DataReleaseController | `index` → ListDataReleases | `governance_remote_data_source.listDataReleases` | governance | REL-03 |
| DataReleaseController | `show` → ShowDataRelease | `governance_remote_data_source.showDataRelease` | governance | REL-03 |
| DataReleaseController | `store` → CreateDataRelease | `governance_remote_data_source.createDataRelease` | governance | REL-03 |
| DataReleaseController | `update` → UpdateDataRelease | `governance_remote_data_source.updateDataRelease` | governance | REL-03 |
| DataReleaseCorrectionController | `__invoke` → CreateCorrectionRelease | `governance_remote_data_source.createCorrectionRelease` | governance | REL-09;AUD-04 |
| DataReleaseImportController | `__invoke` → ImportReleaseBatch | `governance_remote_data_source.importReleaseBatch` | governance | REL-04;NFR-PER-03;NFR-REL-03 |
| DataReleaseImportController | `show` → ShowReleaseImport | `governance_remote_data_source.showReleaseImport` | governance | REL-05;NFR-PER-03 |
| DataReleaseInspectionController | `__invoke` → InspectRelease | `governance_remote_data_source.inspectRelease` | governance | AUD-02 |
| DataReleasePublicationController | `__invoke` → PublishRelease | `governance_remote_data_source.publishRelease` | governance | REL-08;DAT-04,07;NFR-REL-03 |
| DataReleaseReviewController | `__invoke` → RecordReleaseReviewDecision | `governance_remote_data_source.recordReleaseReviewDecision` | governance | REL-07;AUD-03;AUTH-09 |
| DataReleaseSubmissionController | `__invoke` → SubmitReleaseForReview | `governance_remote_data_source.submitReleaseForReview` | governance | REL-06 |
| DataReleaseValidationController | `__invoke` → ValidateRelease | `governance_remote_data_source.validateRelease` | governance | REL-05 |
| DataSourceController | `destroy` → DeleteDataSource | `governance_remote_data_source.deleteDataSource` | governance | REL-01,02;STD-01 |
| DataSourceController | `index` → ListDataSources | `governance_remote_data_source.listDataSources` | governance | REL-01,02;STD-01 |
| DataSourceController | `show` → ShowDataSource | `governance_remote_data_source.showDataSource` | governance | REL-01,02;STD-01 |
| DataSourceController | `store` → CreateDataSource | `governance_remote_data_source.createDataSource` | governance | REL-01,02;STD-01 |
| DataSourceController | `update` → UpdateDataSource | `governance_remote_data_source.updateDataSource` | governance | REL-01,02;STD-01 |
| OperationalReleaseController | `__invoke` → SelectOperationalRelease | `governance_remote_data_source.selectOperationalRelease` | governance | REL-12 (phase 2) |

#### `staff/medical-content.php` (16 routes) to `core/api/endpoints/medical_content_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| DiseaseStageController | `index` → ListDiseaseStages | `medical_content_remote_data_source.listDiseaseStages` | medical_content | STD-03 |
| DiseaseStageController | `show` → ShowDiseaseStage | `medical_content_remote_data_source.showDiseaseStage` | medical_content | STD-03 |
| DiseaseStageController | `store` → CreateDiseaseStage | `medical_content_remote_data_source.createDiseaseStage` | medical_content | STD-03 |
| DiseaseStageController | `update` → UpdateDiseaseStage | `medical_content_remote_data_source.updateDiseaseStage` | medical_content | STD-03 |
| HealthConditionController | `index` → ListHealthConditions | `medical_content_remote_data_source.listHealthConditions` | medical_content | REF-05,08 |
| HealthConditionController | `show` → ShowHealthCondition | `medical_content_remote_data_source.showHealthCondition` | medical_content | REF-05,08 |
| HealthConditionController | `store` → CreateHealthCondition | `medical_content_remote_data_source.createHealthCondition` | medical_content | REF-05,08 |
| HealthConditionController | `update` → UpdateHealthCondition | `medical_content_remote_data_source.updateHealthCondition` | medical_content | REF-05,08 |
| HealthConditionDeactivationController | `destroy` → ReactivateHealthCondition | `medical_content_remote_data_source.reactivateHealthCondition` | medical_content | REF-05,08;REF-07 |
| HealthConditionDeactivationController | `store` → DeactivateHealthCondition | `medical_content_remote_data_source.deactivateHealthCondition` | medical_content | REF-05,08;REF-07 |
| HealthIndicatorController | `index` → ListHealthIndicators | `medical_content_remote_data_source.listHealthIndicators` | medical_content | REF-06,08 |
| HealthIndicatorController | `show` → ShowHealthIndicator | `medical_content_remote_data_source.showHealthIndicator` | medical_content | REF-06,08 |
| HealthIndicatorController | `store` → CreateHealthIndicator | `medical_content_remote_data_source.createHealthIndicator` | medical_content | REF-06,08 |
| HealthIndicatorController | `update` → UpdateHealthIndicator | `medical_content_remote_data_source.updateHealthIndicator` | medical_content | REF-06,08 |
| HealthIndicatorDeactivationController | `destroy` → ReactivateHealthIndicator | `medical_content_remote_data_source.reactivateHealthIndicator` | medical_content | REF-06,08;REF-07 |
| HealthIndicatorDeactivationController | `store` → DeactivateHealthIndicator | `medical_content_remote_data_source.deactivateHealthIndicator` | medical_content | REF-06,08;REF-07 |

#### `staff/recipes.php` (24 routes) to `core/api/endpoints/recipes_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| DishController | `index` → ListDishes | `recipes_remote_data_source.listDishes` | recipes | REC-01,08 |
| DishController | `show` → ShowDish | `recipes_remote_data_source.showDish` | recipes | REC-01,08 |
| DishController | `store` → CreateDish | `recipes_remote_data_source.createDish` | recipes | REC-01,08 |
| DishController | `update` → UpdateDish | `recipes_remote_data_source.updateDish` | recipes | REC-01,08 |
| DishDeactivationController | `destroy` → ReactivateDish | `recipes_remote_data_source.reactivateDish` | recipes | REC-01,08;REF-07 |
| DishDeactivationController | `store` → DeactivateDish | `recipes_remote_data_source.deactivateDish` | recipes | REC-01,08;REF-07 |
| RecipeAllergensController | `__invoke` → ResolveRecipeAllergens | `recipes_remote_data_source.resolveRecipeAllergens` | recipes | REC-07 |
| RecipeCompletenessController | `__invoke` → ValidateRecipeCompleteness | `recipes_remote_data_source.validateRecipeCompleteness` | recipes | REC-09 |
| RecipeController | `index` → ListRecipes | `recipes_remote_data_source.listRecipes` | recipes | REC-02 |
| RecipeController | `show` → ShowRecipe | `recipes_remote_data_source.showRecipe` | recipes | REC-02 |
| RecipeController | `store` → CreateRecipe | `recipes_remote_data_source.createRecipe` | recipes | REC-02 |
| RecipeController | `update` → UpdateRecipe | `recipes_remote_data_source.updateRecipe` | recipes | REC-02 |
| RecipeDeactivationController | `destroy` → ReactivateRecipe | `recipes_remote_data_source.reactivateRecipe` | recipes | REC-02;REF-07 |
| RecipeDeactivationController | `store` → DeactivateRecipe | `recipes_remote_data_source.deactivateRecipe` | recipes | REC-02;REF-07 |
| RecipeIngredientController | `destroy` → DeleteRecipeIngredient | `recipes_remote_data_source.deleteRecipeIngredient` | recipes | REC-03,04 |
| RecipeIngredientController | `index` → ListRecipeIngredients | `recipes_remote_data_source.listRecipeIngredients` | recipes | REC-03,04 |
| RecipeIngredientController | `show` → ShowRecipeIngredient | `recipes_remote_data_source.showRecipeIngredient` | recipes | REC-03,04 |
| RecipeIngredientController | `store` → CreateRecipeIngredient | `recipes_remote_data_source.createRecipeIngredient` | recipes | REC-03,04 |
| RecipeIngredientController | `update` → UpdateRecipeIngredient | `recipes_remote_data_source.updateRecipeIngredient` | recipes | REC-03,04 |
| RecipeIngredientOrderController | `__invoke` → ReorderRecipeIngredients | `recipes_remote_data_source.reorderRecipeIngredients` | recipes | REC-03 |
| RecipeNutritionController | `__invoke` → CalculateRecipeNutrition | `recipes_remote_data_source.calculateRecipeNutrition` | recipes | REC-04,05,06 |
| RecipeReviewController | `__invoke` → ReviewRecipe | `recipes_remote_data_source.reviewRecipe` | recipes | REC-10;AUD-03;AUTH-09 |
| RecipeSubmissionController | `__invoke` → SubmitRecipeForReview | `recipes_remote_data_source.submitRecipeForReview` | recipes | REC-09 |
| RecipeVersionController | `__invoke` → CreateRecipeVersion | `recipes_remote_data_source.createRecipeVersion` | recipes | REC-08 |

#### `staff/reference.php` (25 routes) to `core/api/endpoints/reference_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| AllergenController | `index` → ListAllergens | `reference_data_remote_data_source.listAllergens` | reference_data | REF-04,08 |
| AllergenController | `show` → ShowAllergen | `reference_data_remote_data_source.showAllergen` | reference_data | REF-04,08 |
| AllergenController | `store` → CreateAllergen | `reference_data_remote_data_source.createAllergen` | reference_data | REF-04,08 |
| AllergenController | `update` → UpdateAllergen | `reference_data_remote_data_source.updateAllergen` | reference_data | REF-04,08 |
| AllergenDeactivationController | `destroy` → ReactivateAllergen | `reference_data_remote_data_source.reactivateAllergen` | reference_data | REF-04,08;REF-07 |
| AllergenDeactivationController | `store` → DeactivateAllergen | `reference_data_remote_data_source.deactivateAllergen` | reference_data | REF-04,08;REF-07 |
| FoodGroupController | `index` → ListFoodGroups | `reference_data_remote_data_source.listFoodGroups` | reference_data | REF-03,08 |
| FoodGroupController | `show` → ShowFoodGroup | `reference_data_remote_data_source.showFoodGroup` | reference_data | REF-03,08 |
| FoodGroupController | `store` → CreateFoodGroup | `reference_data_remote_data_source.createFoodGroup` | reference_data | REF-03,08 |
| FoodGroupController | `update` → UpdateFoodGroup | `reference_data_remote_data_source.updateFoodGroup` | reference_data | REF-03,08 |
| FoodGroupDeactivationController | `destroy` → ReactivateFoodGroup | `reference_data_remote_data_source.reactivateFoodGroup` | reference_data | REF-03,08;REF-07 |
| FoodGroupDeactivationController | `store` → DeactivateFoodGroup | `reference_data_remote_data_source.deactivateFoodGroup` | reference_data | REF-03,08;REF-07 |
| FoodGroupParentController | `__invoke` → MoveFoodGroup | `reference_data_remote_data_source.moveFoodGroup` | reference_data | REF-03 |
| MeasurementUnitController | `index` → ListMeasurementUnits | `reference_data_remote_data_source.listMeasurementUnits` | reference_data | REF-01,08 |
| MeasurementUnitController | `show` → ShowMeasurementUnit | `reference_data_remote_data_source.showMeasurementUnit` | reference_data | REF-01,08 |
| MeasurementUnitController | `store` → CreateMeasurementUnit | `reference_data_remote_data_source.createMeasurementUnit` | reference_data | REF-01,08 |
| MeasurementUnitController | `update` → UpdateMeasurementUnit | `reference_data_remote_data_source.updateMeasurementUnit` | reference_data | REF-01,08 |
| MeasurementUnitDeactivationController | `destroy` → ReactivateMeasurementUnit | `reference_data_remote_data_source.reactivateMeasurementUnit` | reference_data | REF-01,08;REF-07 |
| MeasurementUnitDeactivationController | `store` → DeactivateMeasurementUnit | `reference_data_remote_data_source.deactivateMeasurementUnit` | reference_data | REF-01,08;REF-07 |
| NutrientController | `index` → ListNutrients | `reference_data_remote_data_source.listNutrients` | reference_data | REF-02,08 |
| NutrientController | `show` → ShowNutrient | `reference_data_remote_data_source.showNutrient` | reference_data | REF-02,08 |
| NutrientController | `store` → CreateNutrient | `reference_data_remote_data_source.createNutrient` | reference_data | REF-02,08 |
| NutrientController | `update` → UpdateNutrient | `reference_data_remote_data_source.updateNutrient` | reference_data | REF-02,08 |
| NutrientDeactivationController | `destroy` → ReactivateNutrient | `reference_data_remote_data_source.reactivateNutrient` | reference_data | REF-02,08;REF-07 |
| NutrientDeactivationController | `store` → DeactivateNutrient | `reference_data_remote_data_source.deactivateNutrient` | reference_data | REF-02,08;REF-07 |

#### `staff/team.php` (7 routes) to `core/api/endpoints/team_endpoints.dart`

| Laravel controller | Method to action | Data source method | Module | Requirement |
|---|---|---|---|---|
| TeamAccountClosureController | `__invoke` → CloseTeamAccount | `team_remote_data_source.closeTeamAccount` | team | AUTH-07 |
| TeamAccountController | `index` → ListTeamAccounts | `team_remote_data_source.listTeamAccounts` | team | AUTH-06 |
| TeamAccountController | `show` → ShowTeamAccount | `team_remote_data_source.showTeamAccount` | team | AUTH-06 |
| TeamAccountController | `store` → CreateTeamAccount | `team_remote_data_source.createTeamAccount` | team | AUTH-06 |
| TeamAccountRoleController | `update` → AssignTeamAccountRole | `team_remote_data_source.assignTeamAccountRole` | team | AUTH-06 |
| TeamAccountSuspensionController | `destroy` → ReactivateTeamAccount | `team_remote_data_source.reactivateTeamAccount` | team | AUTH-07 |
| TeamAccountSuspensionController | `store` → SuspendTeamAccount | `team_remote_data_source.suspendTeamAccount` | team | AUTH-07,10 |

Shared routes used by the auth module: login, password-reset request, password reset, version (from `public.php`); account show and update, logout, password change, token rotation (from `account.php`).

## 11. Requirement coverage

Every admin-relevant code below appears in the notes of at least one file (checked by script).

| Group | In scope | Covered | Where |
|---|---|---|---|
| AUTH | 02, 03, 04, 05, 06, 07, 08, 09, 10, 12 | 10 of 10 | app, auth, core/admin, core/api, core/session, governance, recipes, shared, team |
| REF | 01, 02, 03, 04, 05, 06, 07, 08 | 8 of 8 | core/admin, core/api, medical_content, reference_data, shared |
| REL | 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 11, 12 | 12 of 12 | core/admin, core/api, dashboard, governance, shared |
| FOOD | 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 11 | 11 of 11 | core/admin, core/api, dashboard, food_catalog, shared |
| REC | 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 11 | 11 of 11 | core/admin, core/api, dashboard, recipes, shared |
| AUD | 01, 02, 03, 04, 05, 06 | 6 of 6 | audit, core/admin, core/api, core/platform, governance, shared, team |
| STD | 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 15 | 11 of 11 | core/admin, core/api, dashboard, governance, medical_content, shared, standards |
| ADM | 01, 02, 03, 04, 05 | 5 of 5 | core/admin, core/api, core/platform, dashboard, shared, system |
| EVL | 01, 02, 03, 04, 05 | 5 of 5 | core/api, evaluation |
| DAT | 04, 05, 07 | 3 of 3 | audit, core/admin, governance, recipes |
| MOB | 10 | 1 of 1 | app, auth, core/api |
| NFR-SEC | 01, 04, 05 | 3 of 3 | app, core/admin, core/api, core/platform, core/session, evaluation, shared |
| NFR-PER | 02, 03 | 2 of 2 | core/admin, core/api, evaluation, governance, shared, system |
| NFR-REL | 01, 02, 03 | 3 of 3 | app, core/admin, core/api, core/platform, core/session, governance, system |
| NFR-USE | 01, 03, 04 | 3 of 3 | app, auth, core/admin, core/api, core/platform, other, shared |
| NFR-MNT | 01, 02, 03, 04, 05 | 5 of 5 | app, core/admin, core/api, other |
| NFR-COMP | 01 | 1 of 1 | other |

Not this application's responsibility:

| Codes | Reason |
|---|---|
| AUTH-01, AUTH-11 | Member registration and closure request: member app only. |
| PRO-*, TRK-*, PRG-*, PLN-*, GEN-* | Member profile, tracking, progress, plans and generation: member app and server. |
| CAL-* | Calculation engine: server (and member app parity); the app only displays results and runs evaluations. |
| FOOD-12, REC-12 | Member-chosen portion and serving scaling: member app. |
| STD-11 to STD-14 | Applying criteria to a member profile: server engine and member display; the app only simulates (STD-15). |
| MOB-01 to MOB-09, MOB-11 to MOB-14 | Offline member app and sync protocol. MOB-10 (client version gate) applies to this application too. |
| DAT-01 to DAT-03, DAT-06 | Server database concerns. DAT-04, DAT-05, DAT-07 are reflected in the UI (immutability, read-only audit, atomic commands). |
| NFR-SEC-02, NFR-SEC-03, NFR-SEC-06, NFR-SEC-07, NFR-COMP-02 | Server hashing and ownership, member privacy policy, local phone database: not applicable to an app with no local database. |

## 12. Project setup

The project is created, not extended. Steps that sit outside the file tree:

| Step | What | Requirement |
|---|---|---|
| 1 | Run `flutter create` in the confirmed Flutter target, then from the monorepo root run `bash Docs/Admin/scaffold_admin.sh <flutter-project-root>`. The script never overwrites, so generated `lib/main.dart`, `pubspec.yaml` and `analysis_options.yaml` are kept and then rewritten as described in section 9, E. | NFR-MNT-01 |
| 2 | Delete the sample counter app and `test/widget_test.dart`. | NFR-MNT-03 |
| 3 | Platform permissions: network access and the system file picker only. No camera, location or contacts. | NFR-SEC-01 |
| 4 | Build with `--dart-define` values for the API base URL and the environment (names fixed in `api_config.dart`). A release build without an HTTPS address stops at the startup error screen. | NFR-SEC-01, NFR-MNT-04 |
| 5 | Once the backend contract exists, CI runs `tool/sync_openapi.sh <backend-root>`, analyze, then test. Until then, run analyze and tests that do not need the OpenAPI fixture; do not create a placeholder contract. The sync script fails if its source is missing. | NFR-MNT-02, NFR-MNT-03 |

## 13. Build order

| Step | Phase | What to build | Done when |
|---|---|---|---|
| 1 | A1 | Project setup (section 12) and wire-independent Flutter foundation only: generic transport abstraction, app bootstrap/shell, architecture, theme, localization and base widgets. Defer endpoint paths, API DTOs, login and account/session restoration until the minimum auth contract exists. | The foundation builds; fake-API and architecture tests pass. No placeholder endpoint contract is needed. |
| 2 | A2 | Section E and module 1 (auth), after the backend auth routes and OpenAPI contract are implemented | An invalid API address shows the startup error; a staff user signs in against staging; navigation shows only permitted modules; a 401 returns to sign-in and then to the same route |
| 3 | A3 | First selected vertical slice (module and workflow to be agreed; reference-data flow is one candidate) | One chosen workflow passes database/API/Flutter integration, focused tests and authorization checks; its OpenAPI operation matches the backend |
| 4 | A4 | Modules 4 and 5 (governance, audit) | A release goes draft, import, validate, submit, review, publish on staging; editing a published release is refused with the correction path |
| 5 | A5 | Module 6 (food catalog) | An item with values, portions and allergens saved with provenance; duplicates and completeness queues work |
| 6 | A6 | Module 7 (recipes) | A recipe with ingredients shows nutrition and allergens, versions on edit, and passes review |
| 7 | A7 | Module 8 (standards) | Both criterion kinds validate, simulate and pass review |
| 8 | A8 | Modules 9 to 12 (team, dashboard and queue, system, evaluation) | KPIs, review queue, settings, backups and an evaluation report work |
| 9 | A9 | Remaining tests, goldens, role matrix, RTL and accessibility pass | All P0 and P1 tests pass |
| 10 | Later | All P2 files | Only when explicitly brought into scope |

After the first vertical slice passes its integration gate, independent later slices may proceed in parallel when their individual contracts and backend routes are ready.

A1 Flutter foundation work may proceed in parallel with backend work and does not require a complete OpenAPI contract. Before A2, agree and implement the minimum authentication contract; then select the first vertical feature slice and define only its required OpenAPI operations, authorization and request/response shapes. Deliver that slice end-to-end across database, Laravel and Flutter, then extend the contract with each next slice. The A2-A8 groupings are a roadmap, not a requirement to implement whole modules at once. Each API-dependent integration must wait for its corresponding Laravel route, contract, authorization and focused tests; the proposed route inventory alone is insufficient.

## 14. Deferred (P2) and never built

P2, listed but not built in the MVP: contact verification screens (AUTH-02, only if policy requires it for staff), operational release selection (REL-12), audit export (AUD-06), reference data export (ADM-05), usability feedback list (EVL-04), the shared download tile, the export format enum and the safe file writer with its test.

Never built: backup restore (console-only in the proposed backend tree, and the UI says so), a nutritionist role or screen (AUTH-12), any member feature, a local database.

Backups: the proposed API tree does not mark listing and requesting a backup as phase 2 (restore and run are), so those two are P1 here even though ADM-04 is "extended" in the requirements.

## 15. Open decisions and findings

1. **State, router and DI libraries.** Assumed Cubit, `go_router` and constructor wiring (assumption 2). Confirm before the first feature; only controllers, `admin_providers.dart` and `admin_router.dart` depend on the choice.
2. **Permissions on the wire.** Ask the API team to return `permissions[]` on login/account and optional `abilities` per resource. Until `backend/config/roles.php` and the response contract exist, use the requirements actor table as a temporary UI hint. Missing or unknown permission data must not grant an action; the server remains authoritative, including for authorship rules.
3. **Review queue.** The proposed route inventory has no route listing everything awaiting review. The current plan composes it from three list calls. Confirm this against the implemented contract; a `GET /staff/review-queue` could be more efficient and consistent.
4. **Separation of duties has no author column** in the proposed API tree. The client cannot know "I authored this" unless `abilities` or an author field is exposed; until then AUTH-09 remains enforced by the server.
5. **Import format.** The proposed backend tree lists three batch-import parsers: `CsvImportParser`, `JsonImportParser` and `XlsxImportParser`. The exact columns and sheet names must come from the implemented server contract. Confirm them with the API team, and whether the API can serve a template, so the import panel can show it. The editor picks the file in the import panel; there is no other source of import files.
6. **OpenAPI is the authority.** The proposed API tree lists controller actions but not URIs or verbs. At the time this plan was drafted, the backend route files were placeholders and OpenAPI was absent. The contract now covers authentication, measurement units, food groups, and dishes; paths, request/response shapes, error codes, enum values, and authorization for all later slices remain provisional until added to the backend contract. Do not invent polling, cancellation, or idempotency behavior not declared by that contract.
7. **Session renewal.** Sanctum has no refresh token. Confirm token lifetime and whether a rotated token leaves a grace period for in-flight requests.
8. **Restore is console-only** in the proposed API tree (finding 10): the app offers none unless the implemented contract changes this boundary.
9. **Health data on screen.** Plan quality review shows member plans. Confirm the server de-identifies them; the app excludes them from screenshots and never caches them.
10. **Staff contact verification** (AUTH-02): only needed if policy requires verifying staff contacts; reserved as P2.
11. **Scale.** 477 `lib` files is large for one app. Module boundaries already forbid cross-imports, so any module can later become a package without redesign.

## 16. What was verified

Static reconciliation against `Docs/PROJECT_TREE.md`: the proposed staff route counts sum to 150 across 9 files (13, 3, 18, 24, 20, 16, 24, 25, 7), and the plan maps those proposed actions to data-source methods. The plan and scaffold list 563 unique paths; every listed file has a function, requirement and priority; paths use only letters, digits and `. _ - /`; feature files sit under `domain`, `application`, `data` or `presentation`, with shared pure-Dart types under `lib/domain/shared`; in-scope requirement codes are covered.

Runtime verification status as of 2026-12-19: the implemented authentication and reference-data slices have Laravel routes, role configuration, and OpenAPI definitions; Flutter analysis and its 12 tests pass. Live end-to-end Flutter-to-API verification and Windows native build/package verification remain pending. The 150-route mapping is still a design-time estimate and must not be described as implemented API coverage.
