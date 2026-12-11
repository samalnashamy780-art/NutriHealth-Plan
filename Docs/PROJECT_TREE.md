# Nutrition Platform — Central Server API: Project Tree

Complete Laravel project tree for the **Central Server API** container: migrations, models, actions, controllers, requests, resources, routes, policies, services and tests.

Derived mechanically from three sources and checked by script before delivery:

- `nutrition_platform_schema_v1_9_final.sql` — 28 tables, every `CHECK … IN (…)` list
- `C3_Central_Server_API_Components.svg` — the 8 Laravel components
- `منظومة_إدارة_النظام_الغذائي.docx` — 173 requirement codes plus the NFR set

Interpretation note: “transfers” is read as **migrations** (DAT-06: schema built by Laravel migrations) and “routs” as **routes**.

Assumptions (change in `docs/compatibility.md`, NFR-COMP-01): PHP 8.3+, Laravel (current release at kickoff), MySQL ≥ 8.0.16 (DAT-02), Sanctum personal access tokens (AUTH-10), Pest.

## 1. Totals

| Item | Count |
|---|---|
| Files in tree | 1921 |
| Migrations (28 tables + 1 deferred-FK + 12 extension + 6 framework) | 47 |
| Models | 40 |
| Actions | 267 |
| Controllers | 150 |
| Routes | 258 |
| Route files | 17 |
| Form requests | 176 |
| API resources | 104 |
| Policies | 31 |
| Enums | 49 |
| Services | 113 |
| Test files | 693 |

## 2. Layering rules (enforced by `tests/Architecture`)

```
Route → Middleware → Controller → FormRequest → Action → Service / Model → Resource
```
- **Controller**: thin. Authorize, call exactly one Action, return a Resource. No queries, no business rules.
- **FormRequest**: all input validation. Unfiltered lists share `PaginatedRequest`.
- **Action**: one use case, one public `execute()`. Owns the DB transaction (DAT-07), raises domain exceptions, fires events.
- **Service**: reusable domain logic with no HTTP knowledge (calculation engine, criteria, release lifecycle, generation pipeline).
- **Model**: relations, casts, scopes only. Published-release rows are guarded by `GuardsPublishedRelease` (DAT-04).
- **Resource**: response shape. State-transition endpoints (`…/activation`, `…/submission`, `…/review`) return the parent entity’s resource.
- **Policy**: role (AUTH-08), ownership (NFR-SEC-03) and separation of duties (AUTH-09). Policies exist per aggregate root; child tables authorize through the parent.

## 3. Naming conventions

| Kind | Pattern | Example |
|---|---|---|
| Migration | `<ts>_create_<table>_table.php`, ordered by FK dependency | `…_000010_create_app_users_table.php` |
| Model | singular PascalCase of the table, under its owning module | `Models/FoodCatalog/FoodItem.php` |
| Action | `<Verb><Noun>Action` | `PublishReleaseAction` |
| Controller | `<Noun>Controller`; invokable for single-purpose endpoints | `DataReleasePublicationController` |
| Sub-resource state | POST creates the state, DELETE reverses it | `POST/DELETE …/deactivation` |
| Request | `<Verb><Noun>Request` | `CreateRecipeRequest` |
| Resource | `<Noun>Resource` | `FoodItemResource` |
| Route files | `routes/api/v1/{public,account}.php`, `member/*.php`, `staff/*.php` | `staff/governance.php` |
| URI | kebab-case plural; literals declared before `{wildcards}`; wildcards constrained | `food-items/duplicates` before `food-items/{foodItem}` |
| Tests | mirror the class path; suffix `Test` | `tests/Feature/Api/V1/Staff/ContentGovernance/…` |

Route prefixes: `public` and `account` → `/api/v1/…`; `member/*` → `/api/v1/…`; `staff/*` → `/api/v1/staff/…`.

## 4. Module map

| Module | Origin | Tables owned | Actions | Controllers | Routes |
|---|---|---|---|---|---|
| `IdentityAccess` | C3: Identity & Access Management | `app_users`, `contact_verifications` [EXT] | 21 | 16 | 20 |
| `HealthProfile` | C3: Health & Dietary Profile Management | `health_observations`, `nutrition_profiles`, `user_food_preferences`, `user_health_conditions` | 16 | 7 | 15 |
| `MedicalContent` | C3: Medical Nutrition Content Management | `disease_stages`, `health_conditions`, `health_indicators`, `indicator_criteria`, `nutrient_criteria` | 35 | 16 | 35 |
| `FoodCatalog` | C3: Food & Meal Catalog Management | `allergens`, `dishes`, `food_allergens`, `food_groups`, `food_items`, `food_nutrient_values`, `food_portions`, `measurement_units`, `nutrients`, `recipe_ingredients`, `recipes` | 74 | 29 | 73 |
| `NutritionLibrary` | C3: Published Nutrition Library Access & Discovery | — (reads other modules) | 19 | 17 | 19 |
| `DietPlan` | C3: Diet Plan Management | `nutrition_plans`, `plan_applied_criteria`, `plan_meal_items`, `plan_meals`, `plan_snapshots` [EXT] | 33 | 19 | 31 |
| `PlanAdherence` | C3: Plan Adherence & Progress Management | `plan_feedback` [EXT], `plan_meal_item_revisions` [EXT], `unplanned_intakes` [EXT], `usability_feedback` [EXT] | 23 | 18 | 23 |
| `ContentGovernance` | Shared kernel (not a C3 box): sources, releases, review, audit | `data_audit_events`, `data_release_imports` [EXT], `data_release_validation_issues` [EXT], `data_releases`, `data_sources` | 24 | 14 | 23 |
| `Synchronization` | Shared kernel (not a C3 box): offline client operations and conflicts | `sync_operations` [EXT] | 6 | 3 | 5 |
| `Administration` | Shared kernel (not a C3 box): dashboard, settings, backup, evaluation | `backup_runs` [EXT], `plan_quality_reviews` [EXT], `system_settings` [EXT] | 16 | 10 | 13 |

`Api` (REST API Interface component) is the cross-cutting layer: `routes/`, `Http/Middleware`, `Http/Requests`, `Http/Resources`, `Exceptions`, `Support/ErrorCode`.

## 5. Project tree

Legend: `[EXT]` = table/migration not in schema v1.9 (see §7) · `(phase 2)` = requirement marked “extended” in the document · `C3-ONLY` = in the C3 diagram but not in the requirements document.

```text
nutrition-platform-api/
├── app/
│   ├── Actions/
│   │   ├── Administration/
│   │   │   ├── Backups/
│   │   │   │   ├── ListBackupsAction.php   # ADM-04;NFR-REL-01
│   │   │   │   ├── RequestBackupAction.php   # ADM-04;NFR-REL-01
│   │   │   │   ├── RestoreBackupAction.php   # ADM-04 (phase 2)
│   │   │   │   └── RunBackupAction.php   # ADM-04 (phase 2)
│   │   │   ├── Dashboard/
│   │   │   │   ├── ComputeDataQualityIndicatorsAction.php   # ADM-02
│   │   │   │   ├── ShowAdminDashboardAction.php   # ADM-01
│   │   │   │   └── ShowDataQualityIndicatorsAction.php   # ADM-02;FOOD-09
│   │   │   ├── Evaluation/
│   │   │   │   ├── IssueEvaluationReportAction.php   # EVL-05
│   │   │   │   ├── ListPlansForQualityReviewAction.php   # EVL-03
│   │   │   │   ├── ListUsabilityFeedbackAction.php   # EVL-04 (phase 2)
│   │   │   │   ├── RecordPlanQualityReviewAction.php   # EVL-03
│   │   │   │   ├── RunCalculationEvaluationAction.php   # EVL-01;CAL-10
│   │   │   │   └── RunCriteriaEvaluationAction.php   # EVL-02;STD-15
│   │   │   ├── Export/
│   │   │   │   └── ExportReferenceDataAction.php   # ADM-05 (phase 2)
│   │   │   └── Settings/
│   │   │       ├── ListSystemSettingsAction.php   # ADM-03
│   │   │       └── UpdateSystemSettingAction.php   # ADM-03
│   │   ├── ContentGovernance/
│   │   │   ├── Audit/
│   │   │   │   ├── ExportAuditEventsAction.php   # AUD-06 (phase 2)
│   │   │   │   ├── ListAuditEventsAction.php   # AUD-05
│   │   │   │   ├── RecordAuditEventAction.php   # AUD-01
│   │   │   │   └── ShowAuditEventAction.php   # AUD-05
│   │   │   ├── Releases/
│   │   │   │   ├── ArchiveReleaseAction.php   # REL-10
│   │   │   │   ├── CompareReleasesAction.php   # REL-11
│   │   │   │   ├── CreateCorrectionReleaseAction.php   # REL-09;AUD-04
│   │   │   │   ├── CreateDataReleaseAction.php   # REL-03
│   │   │   │   ├── ImportReleaseBatchAction.php   # REL-04;NFR-PER-03;NFR-REL-03
│   │   │   │   ├── InspectReleaseAction.php   # AUD-02
│   │   │   │   ├── ListDataReleasesAction.php   # REL-03
│   │   │   │   ├── PublishReleaseAction.php   # REL-08;DAT-04,07;NFR-REL-03
│   │   │   │   ├── RecordReleaseReviewDecisionAction.php   # REL-07;AUD-03;AUTH-09
│   │   │   │   ├── SelectOperationalReleaseAction.php   # REL-12 (phase 2)
│   │   │   │   ├── ShowDataReleaseAction.php   # REL-03
│   │   │   │   ├── ShowReleaseImportAction.php   # REL-05;NFR-PER-03
│   │   │   │   ├── SubmitReleaseForReviewAction.php   # REL-06
│   │   │   │   ├── UpdateDataReleaseAction.php   # REL-03
│   │   │   │   └── ValidateReleaseAction.php   # REL-05
│   │   │   └── Sources/
│   │   │       ├── CreateDataSourceAction.php   # REL-01,02;STD-01
│   │   │       ├── DeleteDataSourceAction.php   # REL-01,02;STD-01
│   │   │       ├── ListDataSourcesAction.php   # REL-01,02;STD-01
│   │   │       ├── ShowDataSourceAction.php   # REL-01,02;STD-01
│   │   │       └── UpdateDataSourceAction.php   # REL-01,02;STD-01
│   │   ├── DietPlan/
│   │   │   ├── Generation/
│   │   │   │   ├── EvaluatePlanComplianceAction.php   # GEN-10,11;STD-11..13;CAL-06
│   │   │   │   ├── GeneratePlanAction.php   # GEN-01..09,13;CAL-11,12;NFR-PER-03
│   │   │   │   ├── ReportGenerationInfeasibilityAction.php   # GEN-15
│   │   │   │   └── ShowGenerationReportAction.php   # GEN-10,11,12,15
│   │   │   ├── MealItems/
│   │   │   │   ├── CreatePlanMealItemAction.php   # PLN-02,03
│   │   │   │   ├── DeletePlanMealItemAction.php   # PLN-02,03
│   │   │   │   ├── ListPlanMealItemsAction.php   # PLN-02,03
│   │   │   │   ├── ShowPlanMealItemAction.php   # PLN-02,03
│   │   │   │   ├── SubstitutePlanMealItemAction.php   # GEN-14
│   │   │   │   └── UpdatePlanMealItemAction.php   # PLN-02,03
│   │   │   ├── Meals/
│   │   │   │   ├── CreatePlanMealAction.php   # PLN-02
│   │   │   │   ├── DeletePlanMealAction.php   # PLN-02
│   │   │   │   ├── ListPlanMealsAction.php   # PLN-02
│   │   │   │   ├── ReorderPlanMealsAction.php   # PLN-02
│   │   │   │   ├── ShowPlanMealAction.php   # PLN-02
│   │   │   │   └── UpdatePlanMealAction.php   # PLN-02
│   │   │   ├── Plans/
│   │   │   │   ├── ActivatePlanAction.php   # PLN-04,05;DAT-07
│   │   │   │   ├── ArchivePlanAction.php   # PLN-04
│   │   │   │   ├── CompletePlanAction.php   # PLN-04
│   │   │   │   ├── CreateManualPlanAction.php   # PLN-01
│   │   │   │   ├── DeleteDraftPlanAction.php   # PLN-01
│   │   │   │   ├── DuplicatePlanAction.php   # PLN-06
│   │   │   │   ├── ListNutritionPlansAction.php   # PLN-07
│   │   │   │   ├── MarkPlanStaleAction.php   # PLN-08
│   │   │   │   ├── PausePlanAction.php   # PLN-04
│   │   │   │   ├── RecalculatePlanAction.php   # PLN-03,08;CAL-05,06
│   │   │   │   ├── ResumePlanAction.php   # PLN-04
│   │   │   │   ├── ShowNutritionPlanAction.php   # PLN-07
│   │   │   │   ├── ShowPlanStalenessAction.php   # PLN-08
│   │   │   │   └── UpdateNutritionPlanAction.php   # PLN-10;PLN-02
│   │   │   └── Views/
│   │   │       ├── ExportPlanPdfAction.php   # PLN-09;NFR-PER-03
│   │   │       ├── ShowPlanDayViewAction.php   # PLN-07;CAL-05
│   │   │       └── ShowPlanWeekViewAction.php   # PLN-07;CAL-05
│   │   ├── FoodCatalog/
│   │   │   ├── Allergens/
│   │   │   │   ├── CreateAllergenAction.php   # REF-04,08
│   │   │   │   ├── DeactivateAllergenAction.php   # REF-04,08;REF-07
│   │   │   │   ├── ListAllergensAction.php   # REF-04,08
│   │   │   │   ├── ReactivateAllergenAction.php   # REF-04,08;REF-07
│   │   │   │   ├── ShowAllergenAction.php   # REF-04,08
│   │   │   │   └── UpdateAllergenAction.php   # REF-04,08
│   │   │   ├── Dishes/
│   │   │   │   ├── CreateDishAction.php   # REC-01,08
│   │   │   │   ├── DeactivateDishAction.php   # REC-01,08;REF-07
│   │   │   │   ├── ListDishesAction.php   # REC-01,08
│   │   │   │   ├── ReactivateDishAction.php   # REC-01,08;REF-07
│   │   │   │   ├── ShowDishAction.php   # REC-01,08
│   │   │   │   └── UpdateDishAction.php   # REC-01,08
│   │   │   ├── FoodAllergens/
│   │   │   │   ├── CreateFoodAllergenAction.php   # FOOD-07
│   │   │   │   ├── DeleteFoodAllergenAction.php   # FOOD-07
│   │   │   │   ├── ListFoodAllergensAction.php   # FOOD-07
│   │   │   │   ├── ShowFoodAllergenAction.php   # FOOD-07
│   │   │   │   └── UpdateFoodAllergenAction.php   # FOOD-07
│   │   │   ├── FoodGroups/
│   │   │   │   ├── CreateFoodGroupAction.php   # REF-03,08
│   │   │   │   ├── DeactivateFoodGroupAction.php   # REF-03,08;REF-07
│   │   │   │   ├── ListFoodGroupsAction.php   # REF-03,08
│   │   │   │   ├── MoveFoodGroupAction.php   # REF-03
│   │   │   │   ├── ReactivateFoodGroupAction.php   # REF-03,08;REF-07
│   │   │   │   ├── ShowFoodGroupAction.php   # REF-03,08
│   │   │   │   └── UpdateFoodGroupAction.php   # REF-03,08
│   │   │   ├── FoodItems/
│   │   │   │   ├── CalculateFoodItemNutritionAction.php   # FOOD-12
│   │   │   │   ├── CreateFoodItemAction.php   # FOOD-01,02,03,10,11
│   │   │   │   ├── DeactivateFoodItemAction.php   # FOOD-01,02,03,10,11;REF-07
│   │   │   │   ├── DetectDuplicateFoodItemsAction.php   # FOOD-08
│   │   │   │   ├── ListFoodItemCompletenessIssuesAction.php   # FOOD-09
│   │   │   │   ├── ListFoodItemsAction.php   # FOOD-01,02,03,10,11
│   │   │   │   ├── ReactivateFoodItemAction.php   # FOOD-01,02,03,10,11;REF-07
│   │   │   │   ├── ShowFoodItemAction.php   # FOOD-01,02,03,10,11
│   │   │   │   └── UpdateFoodItemAction.php   # FOOD-01,02,03,10,11
│   │   │   ├── Ingredients/
│   │   │   │   ├── CreateRecipeIngredientAction.php   # REC-03,04
│   │   │   │   ├── DeleteRecipeIngredientAction.php   # REC-03,04
│   │   │   │   ├── ListRecipeIngredientsAction.php   # REC-03,04
│   │   │   │   ├── ReorderRecipeIngredientsAction.php   # REC-03
│   │   │   │   ├── ShowRecipeIngredientAction.php   # REC-03,04
│   │   │   │   └── UpdateRecipeIngredientAction.php   # REC-03,04
│   │   │   ├── NutrientValues/
│   │   │   │   ├── CreateFoodNutrientValueAction.php   # FOOD-04,05
│   │   │   │   ├── DeleteFoodNutrientValueAction.php   # FOOD-04,05
│   │   │   │   ├── ListFoodNutrientValuesAction.php   # FOOD-04,05
│   │   │   │   ├── ShowFoodNutrientValueAction.php   # FOOD-04,05
│   │   │   │   └── UpdateFoodNutrientValueAction.php   # FOOD-04,05
│   │   │   ├── Nutrients/
│   │   │   │   ├── CreateNutrientAction.php   # REF-02,08
│   │   │   │   ├── DeactivateNutrientAction.php   # REF-02,08;REF-07
│   │   │   │   ├── ListNutrientsAction.php   # REF-02,08
│   │   │   │   ├── ReactivateNutrientAction.php   # REF-02,08;REF-07
│   │   │   │   ├── ShowNutrientAction.php   # REF-02,08
│   │   │   │   └── UpdateNutrientAction.php   # REF-02,08
│   │   │   ├── Portions/
│   │   │   │   ├── CreateFoodPortionAction.php   # FOOD-06
│   │   │   │   ├── DeleteFoodPortionAction.php   # FOOD-06
│   │   │   │   ├── ListFoodPortionsAction.php   # FOOD-06
│   │   │   │   ├── SetDefaultFoodPortionAction.php   # FOOD-06
│   │   │   │   ├── ShowFoodPortionAction.php   # FOOD-06
│   │   │   │   └── UpdateFoodPortionAction.php   # FOOD-06
│   │   │   ├── Recipes/
│   │   │   │   ├── CalculateRecipeNutritionAction.php   # REC-04,05,06
│   │   │   │   ├── CreateRecipeAction.php   # REC-02
│   │   │   │   ├── CreateRecipeVersionAction.php   # REC-08
│   │   │   │   ├── DeactivateRecipeAction.php   # REC-02;REF-07
│   │   │   │   ├── ListRecipesAction.php   # REC-02
│   │   │   │   ├── ReactivateRecipeAction.php   # REC-02;REF-07
│   │   │   │   ├── ResolveRecipeAllergensAction.php   # REC-07
│   │   │   │   ├── ReviewRecipeAction.php   # REC-10;AUD-03;AUTH-09
│   │   │   │   ├── ShowRecipeAction.php   # REC-02
│   │   │   │   ├── SubmitRecipeForReviewAction.php   # REC-09
│   │   │   │   ├── UpdateRecipeAction.php   # REC-02
│   │   │   │   └── ValidateRecipeCompletenessAction.php   # REC-09
│   │   │   └── Units/
│   │   │       ├── CreateMeasurementUnitAction.php   # REF-01,08
│   │   │       ├── DeactivateMeasurementUnitAction.php   # REF-01,08;REF-07
│   │   │       ├── ListMeasurementUnitsAction.php   # REF-01,08
│   │   │       ├── ReactivateMeasurementUnitAction.php   # REF-01,08;REF-07
│   │   │       ├── ShowMeasurementUnitAction.php   # REF-01,08
│   │   │       └── UpdateMeasurementUnitAction.php   # REF-01,08
│   │   ├── HealthProfile/
│   │   │   ├── Conditions/
│   │   │   │   ├── AddUserHealthConditionAction.php   # PRO-03,05
│   │   │   │   ├── ChangeUserHealthConditionStatusAction.php   # PRO-04
│   │   │   │   ├── ListUserHealthConditionsAction.php   # PRO-03
│   │   │   │   ├── ShowUserHealthConditionAction.php   # PRO-03
│   │   │   │   └── UpdateUserHealthConditionAction.php   # PRO-04,05
│   │   │   ├── Observations/
│   │   │   │   ├── ListHealthObservationsAction.php   # PRO-07
│   │   │   │   ├── RecordHealthObservationAction.php   # PRO-06,09
│   │   │   │   ├── ShowHealthObservationAction.php   # PRO-07
│   │   │   │   └── ShowHealthObservationTrendAction.php   # PRO-07
│   │   │   ├── Preferences/
│   │   │   │   ├── ListUserFoodPreferencesAction.php   # PRO-10
│   │   │   │   ├── RemoveUserFoodPreferenceAction.php   # PRO-10
│   │   │   │   └── SetUserFoodPreferenceAction.php   # PRO-10,11
│   │   │   └── Profile/
│   │   │       ├── DetectProfileChangeImpactAction.php   # PLN-08;PRO-02
│   │   │       ├── SaveNutritionProfileAction.php   # PRO-01,02
│   │   │       ├── ShowNutritionProfileAction.php   # PRO-01
│   │   │       └── ShowProfileMetricsAction.php   # PRO-08
│   │   ├── IdentityAccess/
│   │   │   ├── Account/
│   │   │   │   ├── CloseAccountAction.php   # AUTH-07,11
│   │   │   │   ├── ExportOwnDataAction.php   # NFR-SEC-06;AUTH-11
│   │   │   │   ├── RequestAccountClosureAction.php   # AUTH-11;NFR-SEC-06
│   │   │   │   ├── ShowOwnAccountAction.php   # AUTH-05
│   │   │   │   └── UpdateOwnAccountAction.php   # AUTH-05
│   │   │   ├── Auth/
│   │   │   │   ├── ChangePasswordAction.php   # AUTH-04,10
│   │   │   │   ├── LoginAction.php   # AUTH-03,10
│   │   │   │   ├── LogoutAction.php   # AUTH-03,10
│   │   │   │   ├── RegisterMemberAction.php   # AUTH-01,02
│   │   │   │   ├── RequestPasswordResetAction.php   # AUTH-04
│   │   │   │   ├── ResendContactVerificationAction.php   # AUTH-02
│   │   │   │   ├── ResetPasswordAction.php   # AUTH-04,10
│   │   │   │   ├── RotateAccessTokenAction.php   # AUTH-10
│   │   │   │   └── VerifyContactAction.php   # AUTH-02
│   │   │   └── Team/
│   │   │       ├── AssignTeamAccountRoleAction.php   # AUTH-06
│   │   │       ├── CloseTeamAccountAction.php   # AUTH-07
│   │   │       ├── CreateTeamAccountAction.php   # AUTH-06
│   │   │       ├── ListTeamAccountsAction.php   # AUTH-06
│   │   │       ├── ReactivateTeamAccountAction.php   # AUTH-07
│   │   │       ├── ShowTeamAccountAction.php   # AUTH-06
│   │   │       └── SuspendTeamAccountAction.php   # AUTH-07,10
│   │   ├── MedicalContent/
│   │   │   ├── Conditions/
│   │   │   │   ├── CreateHealthConditionAction.php   # REF-05,08
│   │   │   │   ├── DeactivateHealthConditionAction.php   # REF-05,08;REF-07
│   │   │   │   ├── ListHealthConditionsAction.php   # REF-05,08
│   │   │   │   ├── ReactivateHealthConditionAction.php   # REF-05,08;REF-07
│   │   │   │   ├── ShowHealthConditionAction.php   # REF-05,08
│   │   │   │   └── UpdateHealthConditionAction.php   # REF-05,08
│   │   │   ├── Criteria/
│   │   │   │   ├── CreateIndicatorCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── CreateNutrientCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── DeleteIndicatorCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── DeleteNutrientCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── ListIndicatorCriteriaAction.php   # STD-02..06,08,09
│   │   │   │   ├── ListNutrientCriteriaAction.php   # STD-02..06,08,09
│   │   │   │   ├── ReviewIndicatorCriterionAction.php   # STD-10;AUD-03;AUTH-09
│   │   │   │   ├── ReviewNutrientCriterionAction.php   # STD-10;AUD-03;AUTH-09
│   │   │   │   ├── ShowIndicatorCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── ShowNutrientCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── SimulateIndicatorCriterionAction.php   # STD-15
│   │   │   │   ├── SimulateNutrientCriterionAction.php   # STD-15
│   │   │   │   ├── SubmitIndicatorCriterionForReviewAction.php   # STD-10
│   │   │   │   ├── SubmitNutrientCriterionForReviewAction.php   # STD-10
│   │   │   │   ├── UpdateIndicatorCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── UpdateNutrientCriterionAction.php   # STD-02..06,08,09
│   │   │   │   ├── ValidateIndicatorCriterionAction.php   # STD-07
│   │   │   │   └── ValidateNutrientCriterionAction.php   # STD-07
│   │   │   ├── Guidance/
│   │   │   │   └── ListApplicableGuidanceAction.php   # STD-11..14
│   │   │   ├── Indicators/
│   │   │   │   ├── CreateHealthIndicatorAction.php   # REF-06,08
│   │   │   │   ├── DeactivateHealthIndicatorAction.php   # REF-06,08;REF-07
│   │   │   │   ├── ListHealthIndicatorsAction.php   # REF-06,08
│   │   │   │   ├── ReactivateHealthIndicatorAction.php   # REF-06,08;REF-07
│   │   │   │   ├── ShowHealthIndicatorAction.php   # REF-06,08
│   │   │   │   └── UpdateHealthIndicatorAction.php   # REF-06,08
│   │   │   └── Stages/
│   │   │       ├── CreateDiseaseStageAction.php   # STD-03
│   │   │       ├── ListDiseaseStagesAction.php   # STD-03
│   │   │       ├── ShowDiseaseStageAction.php   # STD-03
│   │   │       └── UpdateDiseaseStageAction.php   # STD-03
│   │   ├── NutritionLibrary/
│   │   │   ├── Discovery/
│   │   │   │   ├── DiscoverProductByImageAction.php   # C3-ONLY
│   │   │   │   └── ListPersonalizedRecommendationsAction.php   # C3-ONLY
│   │   │   ├── Foods/
│   │   │   │   ├── CalculateFoodPortionNutritionAction.php   # FOOD-12;CAL-04
│   │   │   │   ├── SearchFoodItemsAction.php   # FOOD-10
│   │   │   │   └── ShowPublishedFoodItemAction.php   # FOOD-11
│   │   │   ├── Recipes/
│   │   │   │   ├── ListPublishedDishesAction.php   # REC-11
│   │   │   │   ├── ScalePublishedRecipeAction.php   # REC-12
│   │   │   │   ├── SearchRecipesAction.php   # REC-11
│   │   │   │   └── ShowPublishedRecipeAction.php   # REC-11
│   │   │   ├── Reference/
│   │   │   │   ├── ListPublishedAllergensAction.php   # REF-04
│   │   │   │   ├── ListPublishedFoodGroupsAction.php   # FOOD-10
│   │   │   │   ├── ListPublishedHealthConditionsAction.php   # REF-05
│   │   │   │   ├── ListPublishedHealthIndicatorsAction.php   # REF-06
│   │   │   │   ├── ListPublishedNutrientsAction.php   # REF-02
│   │   │   │   └── ListPublishedUnitsAction.php   # REF-01
│   │   │   ├── Release/
│   │   │   │   └── ShowActiveReleaseMetadataAction.php   # MOB-03
│   │   │   └── Sync/
│   │   │       ├── DownloadReferenceBundleAction.php   # MOB-02;NFR-PER-02
│   │   │       ├── DownloadReferenceDeltaAction.php   # MOB-03;NFR-PER-02
│   │   │       └── ShowReferenceManifestAction.php   # MOB-02,03
│   │   ├── PlanAdherence/
│   │   │   ├── Feedback/
│   │   │   │   ├── ListPlanFeedbackAction.php   # PRG-07
│   │   │   │   ├── SubmitPlanFeedbackAction.php   # PRG-07
│   │   │   │   └── SubmitUsabilityFeedbackAction.php   # EVL-04 (phase 2)
│   │   │   ├── Progress/
│   │   │   │   ├── ComparePlannedVsActualAction.php   # PRG-02
│   │   │   │   ├── ListRepeatedDeviationsAction.php   # PRG-03
│   │   │   │   ├── ShowDailyAdherenceAction.php   # PRG-01
│   │   │   │   ├── ShowMeasurementProgressAction.php   # PRG-05
│   │   │   │   ├── ShowPeriodicSummaryAction.php   # PRG-06
│   │   │   │   ├── ShowWeeklyAdherenceAction.php   # PRG-01
│   │   │   │   └── SuggestPlanReevaluationAction.php   # PRG-04
│   │   │   ├── Tracking/
│   │   │   │   ├── CalculateActualIntakeAction.php   # TRK-06;CAL-05
│   │   │   │   ├── CorrectConsumptionRecordAction.php   # TRK-08
│   │   │   │   ├── ListConsumptionHistoryAction.php   # TRK-07,08
│   │   │   │   ├── MarkMealStatusAction.php   # TRK-02
│   │   │   │   ├── RecordItemConsumptionAction.php   # TRK-03,04,06;CAL-04
│   │   │   │   ├── RecordItemNoteAction.php   # TRK-07
│   │   │   │   ├── RecordMealNoteAction.php   # TRK-07
│   │   │   │   └── ShowTodayMealsAction.php   # TRK-01
│   │   │   └── Unplanned/
│   │   │       ├── CreateUnplannedIntakeAction.php   # TRK-05 (phase 2)
│   │   │       ├── DeleteUnplannedIntakeAction.php   # TRK-05 (phase 2)
│   │   │       ├── ListUnplannedIntakesAction.php   # TRK-05 (phase 2)
│   │   │       ├── ShowUnplannedIntakeAction.php   # TRK-05 (phase 2)
│   │   │       └── UpdateUnplannedIntakeAction.php   # TRK-05 (phase 2)
│   │   └── Synchronization/
│   │       ├── Conflicts/
│   │       │   ├── ListSyncConflictsAction.php   # MOB-07
│   │       │   └── ResolveSyncConflictAction.php   # MOB-07
│   │       └── Operations/
│   │           ├── ListSyncOperationsAction.php   # MOB-09
│   │           ├── ProcessClientOperationAction.php   # MOB-06,07,14
│   │           ├── PushClientOperationsAction.php   # MOB-06,14;NFR-REL-02,03
│   │           └── ShowSyncOperationAction.php   # MOB-09,14
│   ├── Casts/
│   │   ├── ApplicabilityConditionsCast.php   # STD-06 JSON
│   │   ├── AuditPayloadCast.php   # old_data/new_data JSON
│   │   ├── DecimalCast.php   # CAL-10 fixed precision
│   │   └── NutrientMapCast.php   # plan_meal_items.planned_nutrients JSON
│   ├── Console/
│   │   └── Commands/
│   │       ├── DetectStalePlansCommand.php   # app:plans:detect-stale  PLN-08
│   │       ├── EvaluateCalculationsCommand.php   # app:evaluate:calculations  EVL-01
│   │       ├── EvaluateCriteriaCommand.php   # app:evaluate:criteria  EVL-02
│   │       ├── ExportCalculationVectorsCommand.php   # app:calc:export-vectors  MOB-13; CAL-10 server/mobile parity
│   │       ├── IssueEvaluationReportCommand.php   # app:evaluate:report  EVL-05
│   │       ├── PruneSyncOperationsCommand.php   # app:sync:prune  NFR-REL-02
│   │       ├── PurgeExpiredContactVerificationsCommand.php   # app:identity:purge-verifications  AUTH-02
│   │       ├── RestoreBackupCommand.php   # app:backup:restore  ADM-04 (console only) (phase 2)
│   │       ├── RunBackupCommand.php   # app:backup:run  ADM-04 (phase 2)
│   │       └── VerifyAuditIntegrityCommand.php   # app:audit:verify  DAT-05
│   ├── Contracts/
│   │   ├── BackupDriver.php
│   │   ├── ContactVerificationSender.php
│   │   ├── ImportParser.php
│   │   ├── NutritionCalculator.php
│   │   ├── PlanPdfRenderer.php
│   │   ├── ReferenceBundleStore.php
│   │   └── ReleaseGuard.php
│   ├── Enums/
│   │   ├── Administration/
│   │   │   ├── BackupStatus.php   # application enum
│   │   │   └── SettingKey.php   # application enum
│   │   ├── ContentGovernance/
│   │   │   ├── AuditAction.php   # CHECK data_audit_events.action_name
│   │   │   ├── AuditEntityType.php   # CHECK data_audit_events.entity_type
│   │   │   ├── AuditEventType.php   # CHECK data_audit_events.event_type
│   │   │   ├── ImportStatus.php   # application enum
│   │   │   ├── IssueSeverity.php   # application enum
│   │   │   ├── PublisherType.php   # CHECK data_sources.publisher_type
│   │   │   ├── ReleaseStatus.php   # CHECK data_releases.release_status
│   │   │   └── SourceType.php   # CHECK data_sources.source_type
│   │   ├── DietPlan/
│   │   │   ├── ConsumptionStatus.php   # CHECK plan_meal_items.consumption_status
│   │   │   ├── MealType.php   # CHECK plan_meals.meal_type
│   │   │   └── PlanStatus.php   # CHECK nutrition_plans.plan_status
│   │   ├── FoodCatalog/
│   │   │   ├── AllergenPresence.php   # CHECK food_allergens.presence_type
│   │   │   ├── NutrientGroup.php   # CHECK nutrients.nutrient_group
│   │   │   └── UnitDimension.php   # CHECK measurement_units.dimension
│   │   ├── HealthProfile/
│   │   │   ├── ActivityLevel.php   # CHECK nutrition_profiles.activity_level
│   │   │   ├── ConditionStatus.php   # CHECK user_health_conditions.condition_status
│   │   │   ├── DietaryPattern.php   # CHECK nutrition_profiles.dietary_pattern
│   │   │   ├── ObservationSource.php   # CHECK health_observations.observation_source
│   │   │   └── PreferenceType.php   # CHECK user_food_preferences.preference_type
│   │   ├── IdentityAccess/
│   │   │   ├── AccountRole.php   # CHECK app_users.account_role
│   │   │   ├── AccountStatus.php   # CHECK app_users.account_status
│   │   │   ├── ContactChannel.php   # application enum
│   │   │   └── VerificationPurpose.php   # application enum
│   │   ├── MedicalContent/
│   │   │   ├── ConditionCategory.php   # CHECK health_conditions.condition_category
│   │   │   ├── ConditionsMatch.php   # CHECK nutrient_criteria.conditions_match
│   │   │   ├── EvidenceGrade.php   # CHECK nutrient_criteria.evidence_grade
│   │   │   ├── IndicatorPurpose.php   # CHECK indicator_criteria.indicator_purpose
│   │   │   ├── IndicatorType.php   # CHECK health_indicators.indicator_type
│   │   │   ├── IntakeReferenceType.php   # CHECK nutrient_criteria.intake_reference_type
│   │   │   ├── RelationshipType.php   # CHECK nutrient_criteria.relationship_type
│   │   │   ├── TruthValue.php   # application enum
│   │   │   └── ValueBasis.php   # CHECK nutrient_criteria.value_basis
│   │   ├── PlanAdherence/
│   │   │   ├── AdherenceState.php   # application enum
│   │   │   └── FeedbackRating.php   # application enum
│   │   ├── Shared/
│   │   │   ├── ExportFormat.php   # application enum
│   │   │   ├── FoodState.php   # CHECK food_nutrient_values.food_state
│   │   │   ├── NutritionGoal.php   # CHECK nutrition_profiles.nutrition_goal
│   │   │   ├── Permission.php   # AUTH-08 permission catalogue
│   │   │   ├── PhysiologicalState.php   # CHECK nutrition_profiles.physiological_state
│   │   │   ├── ReviewDecision.php   # CHECK data_audit_events.review_decision
│   │   │   ├── ReviewStatus.php   # CHECK recipes.approval_status
│   │   │   ├── Severity.php   # CHECK user_health_conditions.severity
│   │   │   ├── Sex.php   # CHECK nutrition_profiles.sex
│   │   │   └── ValueKind.php   # CHECK health_indicators.value_kind
│   │   └── Synchronization/
│   │       ├── ConflictPolicy.php   # application enum
│   │       ├── SyncOperationStatus.php   # application enum
│   │       └── SyncOperationType.php   # application enum
│   ├── Events/
│   │   ├── ContentGovernance/
│   │   │   ├── DataReleaseArchived.php
│   │   │   ├── DataReleasePublished.php
│   │   │   ├── DataReleaseReviewed.php
│   │   │   └── DataReleaseSubmitted.php
│   │   ├── DietPlan/
│   │   │   ├── NutritionPlanActivated.php
│   │   │   └── NutritionPlanGenerated.php
│   │   ├── HealthProfile/
│   │   │   └── ProfileChanged.php
│   │   ├── IdentityAccess/
│   │   │   ├── AccountClosed.php
│   │   │   ├── AccountSuspended.php
│   │   │   ├── MemberRegistered.php
│   │   │   └── PasswordChanged.php
│   │   └── PlanAdherence/
│   │       └── ConsumptionRecorded.php
│   ├── Exceptions/
│   │   ├── ActivePlanOverlapException.php   # PLN-05
│   │   ├── ApiExceptionRenderer.php   # maps every exception to the error envelope; hides secrets (NFR-SEC-05)
│   │   ├── AuditLogImmutableException.php   # DAT-05
│   │   ├── ClientVersionUnsupportedException.php   # MOB-10
│   │   ├── DomainException.php   # base: error code, HTTP status, translated message
│   │   ├── GenerationInfeasibleException.php   # GEN-15
│   │   ├── ImportValidationFailedException.php   # REL-05
│   │   ├── InvalidStateTransitionException.php   # PLN-04; REL state machine
│   │   ├── MissingPortionConversionException.php   # CAL-02
│   │   ├── ReleaseNotEditableException.php   # DAT-04
│   │   ├── ReleaseNotPublishableException.php   # REL-08
│   │   ├── SeparationOfDutiesException.php   # AUTH-09
│   │   ├── SourceInUseException.php   # REL-02
│   │   ├── SyncConflictException.php   # MOB-07
│   │   └── UnitDimensionMismatchException.php   # CAL-01
│   ├── Http/
│   │   ├── Controllers/
│   │   │   ├── Api/
│   │   │   │   └── V1/
│   │   │   │       ├── Account/
│   │   │   │       │   └── IdentityAccess/
│   │   │   │       │       ├── AccountClosureRequestController.php   # __invoke→RequestAccountClosure
│   │   │   │       │       ├── AccountController.php   # show→ShowOwnAccount, update→UpdateOwnAccount
│   │   │   │       │       ├── LogoutController.php   # __invoke→Logout
│   │   │   │       │       ├── MemberDataExportController.php   # __invoke→ExportOwnData
│   │   │   │       │       ├── PasswordChangeController.php   # __invoke→ChangePassword
│   │   │   │       │       └── RotateTokenController.php   # __invoke→RotateAccessToken
│   │   │   │       ├── Member/
│   │   │   │       │   ├── DietPlan/
│   │   │   │       │   │   ├── NutritionPlanController.php   # destroy→DeleteDraftPlan, index→ListNutritionPlans, show→ShowNutritionPlan, store→CreateManualPlan, update→UpdateNutritionPlan
│   │   │   │       │   │   ├── PlanActivationController.php   # __invoke→ActivatePlan
│   │   │   │       │   │   ├── PlanArchiveController.php   # __invoke→ArchivePlan
│   │   │   │       │   │   ├── PlanCompletionController.php   # __invoke→CompletePlan
│   │   │   │       │   │   ├── PlanComplianceReportController.php   # __invoke→EvaluatePlanCompliance
│   │   │   │       │   │   ├── PlanDayViewController.php   # __invoke→ShowPlanDayView
│   │   │   │       │   │   ├── PlanDuplicateController.php   # __invoke→DuplicatePlan
│   │   │   │       │   │   ├── PlanExportController.php   # __invoke→ExportPlanPdf
│   │   │   │       │   │   ├── PlanGenerationController.php   # __invoke→GeneratePlan
│   │   │   │       │   │   ├── PlanGenerationReportController.php   # __invoke→ShowGenerationReport
│   │   │   │       │   │   ├── PlanMealController.php   # destroy→DeletePlanMeal, index→ListPlanMeals, show→ShowPlanMeal, store→CreatePlanMeal, update→UpdatePlanMeal
│   │   │   │       │   │   ├── PlanMealItemController.php   # destroy→DeletePlanMealItem, index→ListPlanMealItems, show→ShowPlanMealItem, store→CreatePlanMealItem, update→UpdatePlanMealItem
│   │   │   │       │   │   ├── PlanMealItemSubstitutionController.php   # __invoke→SubstitutePlanMealItem
│   │   │   │       │   │   ├── PlanMealOrderController.php   # __invoke→ReorderPlanMeals
│   │   │   │       │   │   ├── PlanPauseController.php   # __invoke→PausePlan
│   │   │   │       │   │   ├── PlanRecalculationController.php   # __invoke→RecalculatePlan
│   │   │   │       │   │   ├── PlanResumeController.php   # __invoke→ResumePlan
│   │   │   │       │   │   ├── PlanStalenessController.php   # __invoke→ShowPlanStaleness
│   │   │   │       │   │   └── PlanWeekViewController.php   # __invoke→ShowPlanWeekView
│   │   │   │       │   ├── HealthProfile/
│   │   │   │       │   │   ├── HealthObservationController.php   # index→ListHealthObservations, show→ShowHealthObservation, store→RecordHealthObservation
│   │   │   │       │   │   ├── HealthObservationTrendController.php   # __invoke→ShowHealthObservationTrend
│   │   │   │       │   │   ├── NutritionProfileController.php   # show→ShowNutritionProfile, upsert→SaveNutritionProfile
│   │   │   │       │   │   ├── ProfileMetricsController.php   # __invoke→ShowProfileMetrics
│   │   │   │       │   │   ├── UserFoodPreferenceController.php   # destroy→RemoveUserFoodPreference, index→ListUserFoodPreferences, upsert→SetUserFoodPreference
│   │   │   │       │   │   ├── UserHealthConditionController.php   # index→ListUserHealthConditions, show→ShowUserHealthCondition, store→AddUserHealthCondition, update→UpdateUserHealthCondition
│   │   │   │       │   │   └── UserHealthConditionStatusController.php   # update→ChangeUserHealthConditionStatus
│   │   │   │       │   ├── MedicalContent/
│   │   │   │       │   │   └── ApplicableGuidanceController.php   # __invoke→ListApplicableGuidance
│   │   │   │       │   ├── NutritionLibrary/
│   │   │   │       │   │   ├── ImageDiscoveryController.php   # __invoke→DiscoverProductByImage
│   │   │   │       │   │   ├── LibraryAllergenController.php   # index→ListPublishedAllergens
│   │   │   │       │   │   ├── LibraryDishController.php   # index→ListPublishedDishes
│   │   │   │       │   │   ├── LibraryFoodGroupController.php   # index→ListPublishedFoodGroups
│   │   │   │       │   │   ├── LibraryFoodItemController.php   # index→SearchFoodItems, show→ShowPublishedFoodItem
│   │   │   │       │   │   ├── LibraryFoodItemNutritionController.php   # __invoke→CalculateFoodPortionNutrition
│   │   │   │       │   │   ├── LibraryHealthConditionController.php   # index→ListPublishedHealthConditions
│   │   │   │       │   │   ├── LibraryHealthIndicatorController.php   # index→ListPublishedHealthIndicators
│   │   │   │       │   │   ├── LibraryNutrientController.php   # index→ListPublishedNutrients
│   │   │   │       │   │   ├── LibraryRecipeController.php   # index→SearchRecipes, show→ShowPublishedRecipe
│   │   │   │       │   │   ├── LibraryRecipeScaleController.php   # __invoke→ScalePublishedRecipe
│   │   │   │       │   │   ├── LibraryReleaseMetadataController.php   # __invoke→ShowActiveReleaseMetadata
│   │   │   │       │   │   ├── LibraryUnitController.php   # index→ListPublishedUnits
│   │   │   │       │   │   ├── RecommendationController.php   # __invoke→ListPersonalizedRecommendations
│   │   │   │       │   │   ├── ReferenceBundleController.php   # __invoke→DownloadReferenceBundle
│   │   │   │       │   │   ├── ReferenceDeltaController.php   # __invoke→DownloadReferenceDelta
│   │   │   │       │   │   └── ReferenceManifestController.php   # __invoke→ShowReferenceManifest
│   │   │   │       │   ├── PlanAdherence/
│   │   │   │       │   │   ├── ActualIntakeController.php   # __invoke→CalculateActualIntake
│   │   │   │       │   │   ├── ConsumptionHistoryController.php   # __invoke→ListConsumptionHistory
│   │   │   │       │   │   ├── DailyAdherenceController.php   # __invoke→ShowDailyAdherence
│   │   │   │       │   │   ├── ItemConsumptionController.php   # __invoke→RecordItemConsumption
│   │   │   │       │   │   ├── ItemConsumptionCorrectionController.php   # __invoke→CorrectConsumptionRecord
│   │   │   │       │   │   ├── ItemNoteController.php   # __invoke→RecordItemNote
│   │   │   │       │   │   ├── MealNoteController.php   # __invoke→RecordMealNote
│   │   │   │       │   │   ├── MealStatusController.php   # __invoke→MarkMealStatus
│   │   │   │       │   │   ├── MeasurementProgressController.php   # __invoke→ShowMeasurementProgress
│   │   │   │       │   │   ├── PeriodicSummaryController.php   # __invoke→ShowPeriodicSummary
│   │   │   │       │   │   ├── PlanFeedbackController.php   # index→ListPlanFeedback, store→SubmitPlanFeedback
│   │   │   │       │   │   ├── PlannedVsActualController.php   # __invoke→ComparePlannedVsActual
│   │   │   │       │   │   ├── ReevaluationSuggestionController.php   # __invoke→SuggestPlanReevaluation
│   │   │   │       │   │   ├── RepeatedDeviationsController.php   # __invoke→ListRepeatedDeviations
│   │   │   │       │   │   ├── TodayMealsController.php   # __invoke→ShowTodayMeals
│   │   │   │       │   │   ├── UnplannedIntakeController.php   # destroy→DeleteUnplannedIntake, index→ListUnplannedIntakes, show→ShowUnplannedIntake, store→CreateUnplannedIntake, update→UpdateUnplannedIntake
│   │   │   │       │   │   ├── UsabilityFeedbackController.php   # __invoke→SubmitUsabilityFeedback
│   │   │   │       │   │   └── WeeklyAdherenceController.php   # __invoke→ShowWeeklyAdherence
│   │   │   │       │   └── Synchronization/
│   │   │   │       │       ├── SyncConflictController.php   # index→ListSyncConflicts, store→ResolveSyncConflict
│   │   │   │       │       ├── SyncOperationController.php   # index→ListSyncOperations, show→ShowSyncOperation
│   │   │   │       │       └── SyncPushController.php   # __invoke→PushClientOperations
│   │   │   │       ├── Public/
│   │   │   │       │   ├── IdentityAccess/
│   │   │   │       │   │   ├── LoginController.php   # __invoke→Login
│   │   │   │       │   │   ├── PasswordResetController.php   # __invoke→ResetPassword
│   │   │   │       │   │   ├── PasswordResetRequestController.php   # __invoke→RequestPasswordReset
│   │   │   │       │   │   ├── RegisterMemberController.php   # __invoke→RegisterMember
│   │   │   │       │   │   ├── ResendContactVerificationController.php   # __invoke→ResendContactVerification
│   │   │   │       │   │   └── VerifyContactController.php   # __invoke→VerifyContact
│   │   │   │       │   └── System/
│   │   │   │       │       └── VersionController.php   # GET system/version → MOB-10; GET system/health
│   │   │   │       └── Staff/
│   │   │   │           ├── Administration/
│   │   │   │           │   ├── AdminDashboardController.php   # __invoke→ShowAdminDashboard
│   │   │   │           │   ├── BackupController.php   # index→ListBackups, store→RequestBackup
│   │   │   │           │   ├── CalculationEvaluationController.php   # __invoke→RunCalculationEvaluation
│   │   │   │           │   ├── CriteriaEvaluationController.php   # __invoke→RunCriteriaEvaluation
│   │   │   │           │   ├── DataQualityIndicatorsController.php   # __invoke→ShowDataQualityIndicators
│   │   │   │           │   ├── EvaluationReportController.php   # __invoke→IssueEvaluationReport
│   │   │   │           │   ├── PlanQualityReviewController.php   # index→ListPlansForQualityReview, store→RecordPlanQualityReview
│   │   │   │           │   ├── ReferenceDataExportController.php   # __invoke→ExportReferenceData
│   │   │   │           │   ├── SystemSettingController.php   # index→ListSystemSettings, update→UpdateSystemSetting
│   │   │   │           │   └── UsabilityFeedbackListController.php   # __invoke→ListUsabilityFeedback
│   │   │   │           ├── ContentGovernance/
│   │   │   │           │   ├── AuditEventController.php   # index→ListAuditEvents, show→ShowAuditEvent
│   │   │   │           │   ├── AuditEventExportController.php   # __invoke→ExportAuditEvents
│   │   │   │           │   ├── DataReleaseArchiveController.php   # __invoke→ArchiveRelease
│   │   │   │           │   ├── DataReleaseComparisonController.php   # __invoke→CompareReleases
│   │   │   │           │   ├── DataReleaseController.php   # index→ListDataReleases, show→ShowDataRelease, store→CreateDataRelease, update→UpdateDataRelease
│   │   │   │           │   ├── DataReleaseCorrectionController.php   # __invoke→CreateCorrectionRelease
│   │   │   │           │   ├── DataReleaseImportController.php   # __invoke→ImportReleaseBatch, show→ShowReleaseImport
│   │   │   │           │   ├── DataReleaseInspectionController.php   # __invoke→InspectRelease
│   │   │   │           │   ├── DataReleasePublicationController.php   # __invoke→PublishRelease
│   │   │   │           │   ├── DataReleaseReviewController.php   # __invoke→RecordReleaseReviewDecision
│   │   │   │           │   ├── DataReleaseSubmissionController.php   # __invoke→SubmitReleaseForReview
│   │   │   │           │   ├── DataReleaseValidationController.php   # __invoke→ValidateRelease
│   │   │   │           │   ├── DataSourceController.php   # destroy→DeleteDataSource, index→ListDataSources, show→ShowDataSource, store→CreateDataSource, update→UpdateDataSource
│   │   │   │           │   └── OperationalReleaseController.php   # __invoke→SelectOperationalRelease
│   │   │   │           ├── FoodCatalog/
│   │   │   │           │   ├── AllergenController.php   # index→ListAllergens, show→ShowAllergen, store→CreateAllergen, update→UpdateAllergen
│   │   │   │           │   ├── AllergenDeactivationController.php   # destroy→ReactivateAllergen, store→DeactivateAllergen
│   │   │   │           │   ├── DishController.php   # index→ListDishes, show→ShowDish, store→CreateDish, update→UpdateDish
│   │   │   │           │   ├── DishDeactivationController.php   # destroy→ReactivateDish, store→DeactivateDish
│   │   │   │           │   ├── FoodAllergenController.php   # destroy→DeleteFoodAllergen, index→ListFoodAllergens, show→ShowFoodAllergen, store→CreateFoodAllergen, update→UpdateFoodAllergen
│   │   │   │           │   ├── FoodGroupController.php   # index→ListFoodGroups, show→ShowFoodGroup, store→CreateFoodGroup, update→UpdateFoodGroup
│   │   │   │           │   ├── FoodGroupDeactivationController.php   # destroy→ReactivateFoodGroup, store→DeactivateFoodGroup
│   │   │   │           │   ├── FoodGroupParentController.php   # __invoke→MoveFoodGroup
│   │   │   │           │   ├── FoodItemCompletenessController.php   # __invoke→ListFoodItemCompletenessIssues
│   │   │   │           │   ├── FoodItemController.php   # index→ListFoodItems, show→ShowFoodItem, store→CreateFoodItem, update→UpdateFoodItem
│   │   │   │           │   ├── FoodItemDeactivationController.php   # destroy→ReactivateFoodItem, store→DeactivateFoodItem
│   │   │   │           │   ├── FoodItemDuplicatesController.php   # __invoke→DetectDuplicateFoodItems
│   │   │   │           │   ├── FoodNutrientValueController.php   # destroy→DeleteFoodNutrientValue, index→ListFoodNutrientValues, show→ShowFoodNutrientValue, store→CreateFoodNutrientValue, update→UpdateFoodNutrientValue
│   │   │   │           │   ├── FoodPortionController.php   # destroy→DeleteFoodPortion, index→ListFoodPortions, show→ShowFoodPortion, store→CreateFoodPortion, update→UpdateFoodPortion
│   │   │   │           │   ├── FoodPortionDefaultController.php   # __invoke→SetDefaultFoodPortion
│   │   │   │           │   ├── MeasurementUnitController.php   # index→ListMeasurementUnits, show→ShowMeasurementUnit, store→CreateMeasurementUnit, update→UpdateMeasurementUnit
│   │   │   │           │   ├── MeasurementUnitDeactivationController.php   # destroy→ReactivateMeasurementUnit, store→DeactivateMeasurementUnit
│   │   │   │           │   ├── NutrientController.php   # index→ListNutrients, show→ShowNutrient, store→CreateNutrient, update→UpdateNutrient
│   │   │   │           │   ├── NutrientDeactivationController.php   # destroy→ReactivateNutrient, store→DeactivateNutrient
│   │   │   │           │   ├── RecipeAllergensController.php   # __invoke→ResolveRecipeAllergens
│   │   │   │           │   ├── RecipeCompletenessController.php   # __invoke→ValidateRecipeCompleteness
│   │   │   │           │   ├── RecipeController.php   # index→ListRecipes, show→ShowRecipe, store→CreateRecipe, update→UpdateRecipe
│   │   │   │           │   ├── RecipeDeactivationController.php   # destroy→ReactivateRecipe, store→DeactivateRecipe
│   │   │   │           │   ├── RecipeIngredientController.php   # destroy→DeleteRecipeIngredient, index→ListRecipeIngredients, show→ShowRecipeIngredient, store→CreateRecipeIngredient, update→UpdateRecipeIngredient
│   │   │   │           │   ├── RecipeIngredientOrderController.php   # __invoke→ReorderRecipeIngredients
│   │   │   │           │   ├── RecipeNutritionController.php   # __invoke→CalculateRecipeNutrition
│   │   │   │           │   ├── RecipeReviewController.php   # __invoke→ReviewRecipe
│   │   │   │           │   ├── RecipeSubmissionController.php   # __invoke→SubmitRecipeForReview
│   │   │   │           │   └── RecipeVersionController.php   # __invoke→CreateRecipeVersion
│   │   │   │           ├── IdentityAccess/
│   │   │   │           │   ├── TeamAccountClosureController.php   # __invoke→CloseTeamAccount
│   │   │   │           │   ├── TeamAccountController.php   # index→ListTeamAccounts, show→ShowTeamAccount, store→CreateTeamAccount
│   │   │   │           │   ├── TeamAccountRoleController.php   # update→AssignTeamAccountRole
│   │   │   │           │   └── TeamAccountSuspensionController.php   # destroy→ReactivateTeamAccount, store→SuspendTeamAccount
│   │   │   │           └── MedicalContent/
│   │   │   │               ├── DiseaseStageController.php   # index→ListDiseaseStages, show→ShowDiseaseStage, store→CreateDiseaseStage, update→UpdateDiseaseStage
│   │   │   │               ├── HealthConditionController.php   # index→ListHealthConditions, show→ShowHealthCondition, store→CreateHealthCondition, update→UpdateHealthCondition
│   │   │   │               ├── HealthConditionDeactivationController.php   # destroy→ReactivateHealthCondition, store→DeactivateHealthCondition
│   │   │   │               ├── HealthIndicatorController.php   # index→ListHealthIndicators, show→ShowHealthIndicator, store→CreateHealthIndicator, update→UpdateHealthIndicator
│   │   │   │               ├── HealthIndicatorDeactivationController.php   # destroy→ReactivateHealthIndicator, store→DeactivateHealthIndicator
│   │   │   │               ├── IndicatorCriterionController.php   # destroy→DeleteIndicatorCriterion, index→ListIndicatorCriteria, show→ShowIndicatorCriterion, store→CreateIndicatorCriterion, update→UpdateIndicatorCriterion
│   │   │   │               ├── IndicatorCriterionReviewController.php   # __invoke→ReviewIndicatorCriterion
│   │   │   │               ├── IndicatorCriterionSimulationController.php   # __invoke→SimulateIndicatorCriterion
│   │   │   │               ├── IndicatorCriterionSubmissionController.php   # __invoke→SubmitIndicatorCriterionForReview
│   │   │   │               ├── IndicatorCriterionValidationController.php   # __invoke→ValidateIndicatorCriterion
│   │   │   │               ├── NutrientCriterionController.php   # destroy→DeleteNutrientCriterion, index→ListNutrientCriteria, show→ShowNutrientCriterion, store→CreateNutrientCriterion, update→UpdateNutrientCriterion
│   │   │   │               ├── NutrientCriterionReviewController.php   # __invoke→ReviewNutrientCriterion
│   │   │   │               ├── NutrientCriterionSimulationController.php   # __invoke→SimulateNutrientCriterion
│   │   │   │               ├── NutrientCriterionSubmissionController.php   # __invoke→SubmitNutrientCriterionForReview
│   │   │   │               └── NutrientCriterionValidationController.php   # __invoke→ValidateNutrientCriterion
│   │   │   └── Controller.php
│   │   ├── Middleware/
│   │   │   ├── AddApiVersionHeaders.php   # NFR-MNT-02
│   │   │   ├── AssignRequestId.php   # NFR-MNT-05
│   │   │   ├── EnsureAccountIsActive.php   # AUTH-02,07,10
│   │   │   ├── EnsureClientVersionCompatible.php   # MOB-10
│   │   │   ├── EnsureRole.php   # AUTH-08
│   │   │   ├── ForbidPublishedMutation.php   # DAT-04 route-level guard
│   │   │   ├── ForceJsonResponse.php
│   │   │   ├── RequireIdempotencyKey.php   # NFR-REL-03; MOB-14
│   │   │   └── SetRequestLocale.php   # NFR-USE-01; MOB-01
│   │   ├── Requests/
│   │   │   └── Api/
│   │   │       └── V1/
│   │   │           ├── Account/
│   │   │           │   └── IdentityAccess/
│   │   │           │       ├── ChangePasswordRequest.php
│   │   │           │       ├── ExportOwnDataRequest.php
│   │   │           │       ├── LogoutRequest.php
│   │   │           │       ├── RequestAccountClosureRequest.php
│   │   │           │       ├── RotateAccessTokenRequest.php
│   │   │           │       └── UpdateOwnAccountRequest.php
│   │   │           ├── Member/
│   │   │           │   ├── DietPlan/
│   │   │           │   │   ├── ActivatePlanRequest.php
│   │   │           │   │   ├── ArchivePlanRequest.php
│   │   │           │   │   ├── CompletePlanRequest.php
│   │   │           │   │   ├── CreateManualPlanRequest.php
│   │   │           │   │   ├── CreatePlanMealItemRequest.php
│   │   │           │   │   ├── CreatePlanMealRequest.php
│   │   │           │   │   ├── DuplicatePlanRequest.php
│   │   │           │   │   ├── EvaluatePlanComplianceRequest.php
│   │   │           │   │   ├── ExportPlanPdfRequest.php
│   │   │           │   │   ├── GeneratePlanRequest.php
│   │   │           │   │   ├── ListNutritionPlansRequest.php
│   │   │           │   │   ├── PausePlanRequest.php
│   │   │           │   │   ├── RecalculatePlanRequest.php
│   │   │           │   │   ├── ReorderPlanMealsRequest.php
│   │   │           │   │   ├── ResumePlanRequest.php
│   │   │           │   │   ├── ShowGenerationReportRequest.php
│   │   │           │   │   ├── ShowPlanDayViewRequest.php
│   │   │           │   │   ├── ShowPlanStalenessRequest.php
│   │   │           │   │   ├── ShowPlanWeekViewRequest.php
│   │   │           │   │   ├── SubstitutePlanMealItemRequest.php
│   │   │           │   │   ├── UpdateNutritionPlanRequest.php
│   │   │           │   │   ├── UpdatePlanMealItemRequest.php
│   │   │           │   │   └── UpdatePlanMealRequest.php
│   │   │           │   ├── HealthProfile/
│   │   │           │   │   ├── AddUserHealthConditionRequest.php
│   │   │           │   │   ├── ChangeUserHealthConditionStatusRequest.php
│   │   │           │   │   ├── ListHealthObservationsRequest.php
│   │   │           │   │   ├── RecordHealthObservationRequest.php
│   │   │           │   │   ├── SaveNutritionProfileRequest.php
│   │   │           │   │   ├── SetUserFoodPreferenceRequest.php
│   │   │           │   │   ├── ShowHealthObservationTrendRequest.php
│   │   │           │   │   ├── ShowProfileMetricsRequest.php
│   │   │           │   │   └── UpdateUserHealthConditionRequest.php
│   │   │           │   ├── MedicalContent/
│   │   │           │   │   └── ListApplicableGuidanceRequest.php
│   │   │           │   ├── NutritionLibrary/
│   │   │           │   │   ├── CalculateFoodPortionNutritionRequest.php
│   │   │           │   │   ├── DiscoverProductByImageRequest.php
│   │   │           │   │   ├── DownloadReferenceBundleRequest.php
│   │   │           │   │   ├── DownloadReferenceDeltaRequest.php
│   │   │           │   │   ├── ListPersonalizedRecommendationsRequest.php
│   │   │           │   │   ├── ScalePublishedRecipeRequest.php
│   │   │           │   │   ├── SearchFoodItemsRequest.php
│   │   │           │   │   ├── SearchRecipesRequest.php
│   │   │           │   │   ├── ShowActiveReleaseMetadataRequest.php
│   │   │           │   │   └── ShowReferenceManifestRequest.php
│   │   │           │   ├── PlanAdherence/
│   │   │           │   │   ├── CalculateActualIntakeRequest.php
│   │   │           │   │   ├── ComparePlannedVsActualRequest.php
│   │   │           │   │   ├── CorrectConsumptionRecordRequest.php
│   │   │           │   │   ├── CreateUnplannedIntakeRequest.php
│   │   │           │   │   ├── ListConsumptionHistoryRequest.php
│   │   │           │   │   ├── ListRepeatedDeviationsRequest.php
│   │   │           │   │   ├── MarkMealStatusRequest.php
│   │   │           │   │   ├── RecordItemConsumptionRequest.php
│   │   │           │   │   ├── RecordItemNoteRequest.php
│   │   │           │   │   ├── RecordMealNoteRequest.php
│   │   │           │   │   ├── ShowDailyAdherenceRequest.php
│   │   │           │   │   ├── ShowMeasurementProgressRequest.php
│   │   │           │   │   ├── ShowPeriodicSummaryRequest.php
│   │   │           │   │   ├── ShowTodayMealsRequest.php
│   │   │           │   │   ├── ShowWeeklyAdherenceRequest.php
│   │   │           │   │   ├── SubmitPlanFeedbackRequest.php
│   │   │           │   │   ├── SubmitUsabilityFeedbackRequest.php
│   │   │           │   │   ├── SuggestPlanReevaluationRequest.php
│   │   │           │   │   └── UpdateUnplannedIntakeRequest.php
│   │   │           │   └── Synchronization/
│   │   │           │       ├── ListSyncOperationsRequest.php
│   │   │           │       ├── PushClientOperationsRequest.php
│   │   │           │       └── ResolveSyncConflictRequest.php
│   │   │           ├── Public/
│   │   │           │   ├── IdentityAccess/
│   │   │           │   │   ├── LoginRequest.php
│   │   │           │   │   ├── RegisterMemberRequest.php
│   │   │           │   │   ├── RequestPasswordResetRequest.php
│   │   │           │   │   ├── ResendContactVerificationRequest.php
│   │   │           │   │   ├── ResetPasswordRequest.php
│   │   │           │   │   └── VerifyContactRequest.php
│   │   │           │   └── System/
│   │   │           │       └── CheckClientCompatibilityRequest.php   # MOB-10
│   │   │           ├── Shared/
│   │   │           │   └── PaginatedRequest.php   # page/per_page/sort validation for every unfiltered list; NFR-PER-02
│   │   │           └── Staff/
│   │   │               ├── Administration/
│   │   │               │   ├── ExportReferenceDataRequest.php
│   │   │               │   ├── IssueEvaluationReportRequest.php
│   │   │               │   ├── ListPlansForQualityReviewRequest.php
│   │   │               │   ├── ListUsabilityFeedbackRequest.php
│   │   │               │   ├── RecordPlanQualityReviewRequest.php
│   │   │               │   ├── RequestBackupRequest.php
│   │   │               │   ├── RunCalculationEvaluationRequest.php
│   │   │               │   ├── RunCriteriaEvaluationRequest.php
│   │   │               │   ├── ShowAdminDashboardRequest.php
│   │   │               │   ├── ShowDataQualityIndicatorsRequest.php
│   │   │               │   └── UpdateSystemSettingRequest.php
│   │   │               ├── ContentGovernance/
│   │   │               │   ├── ArchiveReleaseRequest.php
│   │   │               │   ├── CompareReleasesRequest.php
│   │   │               │   ├── CreateCorrectionReleaseRequest.php
│   │   │               │   ├── CreateDataReleaseRequest.php
│   │   │               │   ├── CreateDataSourceRequest.php
│   │   │               │   ├── ExportAuditEventsRequest.php
│   │   │               │   ├── ImportReleaseBatchRequest.php
│   │   │               │   ├── InspectReleaseRequest.php
│   │   │               │   ├── ListAuditEventsRequest.php
│   │   │               │   ├── ListDataReleasesRequest.php
│   │   │               │   ├── PublishReleaseRequest.php
│   │   │               │   ├── RecordReleaseReviewDecisionRequest.php
│   │   │               │   ├── SelectOperationalReleaseRequest.php
│   │   │               │   ├── SubmitReleaseForReviewRequest.php
│   │   │               │   ├── UpdateDataReleaseRequest.php
│   │   │               │   ├── UpdateDataSourceRequest.php
│   │   │               │   └── ValidateReleaseRequest.php
│   │   │               ├── FoodCatalog/
│   │   │               │   ├── CalculateRecipeNutritionRequest.php
│   │   │               │   ├── CreateAllergenRequest.php
│   │   │               │   ├── CreateDishRequest.php
│   │   │               │   ├── CreateFoodAllergenRequest.php
│   │   │               │   ├── CreateFoodGroupRequest.php
│   │   │               │   ├── CreateFoodItemRequest.php
│   │   │               │   ├── CreateFoodNutrientValueRequest.php
│   │   │               │   ├── CreateFoodPortionRequest.php
│   │   │               │   ├── CreateMeasurementUnitRequest.php
│   │   │               │   ├── CreateNutrientRequest.php
│   │   │               │   ├── CreateRecipeIngredientRequest.php
│   │   │               │   ├── CreateRecipeRequest.php
│   │   │               │   ├── CreateRecipeVersionRequest.php
│   │   │               │   ├── DeactivateAllergenRequest.php
│   │   │               │   ├── DeactivateDishRequest.php
│   │   │               │   ├── DeactivateFoodGroupRequest.php
│   │   │               │   ├── DeactivateFoodItemRequest.php
│   │   │               │   ├── DeactivateMeasurementUnitRequest.php
│   │   │               │   ├── DeactivateNutrientRequest.php
│   │   │               │   ├── DeactivateRecipeRequest.php
│   │   │               │   ├── DetectDuplicateFoodItemsRequest.php
│   │   │               │   ├── ListFoodItemCompletenessIssuesRequest.php
│   │   │               │   ├── ListFoodItemsRequest.php
│   │   │               │   ├── ListRecipesRequest.php
│   │   │               │   ├── MoveFoodGroupRequest.php
│   │   │               │   ├── ReorderRecipeIngredientsRequest.php
│   │   │               │   ├── ResolveRecipeAllergensRequest.php
│   │   │               │   ├── ReviewRecipeRequest.php
│   │   │               │   ├── SetDefaultFoodPortionRequest.php
│   │   │               │   ├── SubmitRecipeForReviewRequest.php
│   │   │               │   ├── UpdateAllergenRequest.php
│   │   │               │   ├── UpdateDishRequest.php
│   │   │               │   ├── UpdateFoodAllergenRequest.php
│   │   │               │   ├── UpdateFoodGroupRequest.php
│   │   │               │   ├── UpdateFoodItemRequest.php
│   │   │               │   ├── UpdateFoodNutrientValueRequest.php
│   │   │               │   ├── UpdateFoodPortionRequest.php
│   │   │               │   ├── UpdateMeasurementUnitRequest.php
│   │   │               │   ├── UpdateNutrientRequest.php
│   │   │               │   ├── UpdateRecipeIngredientRequest.php
│   │   │               │   ├── UpdateRecipeRequest.php
│   │   │               │   └── ValidateRecipeCompletenessRequest.php
│   │   │               ├── IdentityAccess/
│   │   │               │   ├── AssignTeamAccountRoleRequest.php
│   │   │               │   ├── CloseTeamAccountRequest.php
│   │   │               │   ├── CreateTeamAccountRequest.php
│   │   │               │   ├── ListTeamAccountsRequest.php
│   │   │               │   └── SuspendTeamAccountRequest.php
│   │   │               └── MedicalContent/
│   │   │                   ├── CreateDiseaseStageRequest.php
│   │   │                   ├── CreateHealthConditionRequest.php
│   │   │                   ├── CreateHealthIndicatorRequest.php
│   │   │                   ├── CreateIndicatorCriterionRequest.php
│   │   │                   ├── CreateNutrientCriterionRequest.php
│   │   │                   ├── DeactivateHealthConditionRequest.php
│   │   │                   ├── DeactivateHealthIndicatorRequest.php
│   │   │                   ├── ListIndicatorCriteriaRequest.php
│   │   │                   ├── ListNutrientCriteriaRequest.php
│   │   │                   ├── ReviewIndicatorCriterionRequest.php
│   │   │                   ├── ReviewNutrientCriterionRequest.php
│   │   │                   ├── SimulateIndicatorCriterionRequest.php
│   │   │                   ├── SimulateNutrientCriterionRequest.php
│   │   │                   ├── SubmitIndicatorCriterionForReviewRequest.php
│   │   │                   ├── SubmitNutrientCriterionForReviewRequest.php
│   │   │                   ├── UpdateDiseaseStageRequest.php
│   │   │                   ├── UpdateHealthConditionRequest.php
│   │   │                   ├── UpdateHealthIndicatorRequest.php
│   │   │                   ├── UpdateIndicatorCriterionRequest.php
│   │   │                   ├── UpdateNutrientCriterionRequest.php
│   │   │                   ├── ValidateIndicatorCriterionRequest.php
│   │   │                   └── ValidateNutrientCriterionRequest.php
│   │   └── Resources/
│   │       └── V1/
│   │           ├── Administration/
│   │           │   ├── AdminDashboardResource.php
│   │           │   ├── BackupResource.php
│   │           │   ├── CalculationEvaluationResource.php
│   │           │   ├── CriteriaEvaluationResource.php
│   │           │   ├── DataQualityIndicatorsResource.php
│   │           │   ├── EvaluationReportResource.php
│   │           │   ├── PlanQualityReviewResource.php
│   │           │   ├── SystemSettingResource.php
│   │           │   └── UsabilityFeedbackListResource.php
│   │           ├── ContentGovernance/
│   │           │   ├── AuditEventExportResource.php
│   │           │   ├── AuditEventResource.php
│   │           │   ├── DataReleaseComparisonResource.php
│   │           │   ├── DataReleaseImportResource.php
│   │           │   ├── DataReleaseInspectionResource.php
│   │           │   ├── DataReleaseResource.php
│   │           │   ├── DataSourceResource.php
│   │           │   └── OperationalReleaseResource.php
│   │           ├── DietPlan/
│   │           │   ├── NutritionPlanResource.php
│   │           │   ├── PlanComplianceReportResource.php
│   │           │   ├── PlanDayViewResource.php
│   │           │   ├── PlanGenerationReportResource.php
│   │           │   ├── PlanGenerationResource.php
│   │           │   ├── PlanMealItemResource.php
│   │           │   ├── PlanMealResource.php
│   │           │   ├── PlanStalenessResource.php
│   │           │   └── PlanWeekViewResource.php
│   │           ├── FoodCatalog/
│   │           │   ├── AllergenResource.php
│   │           │   ├── DishResource.php
│   │           │   ├── FoodAllergenResource.php
│   │           │   ├── FoodGroupResource.php
│   │           │   ├── FoodItemCompletenessResource.php
│   │           │   ├── FoodItemDuplicatesResource.php
│   │           │   ├── FoodItemResource.php
│   │           │   ├── FoodNutrientValueResource.php
│   │           │   ├── FoodPortionResource.php
│   │           │   ├── MeasurementUnitResource.php
│   │           │   ├── NutrientResource.php
│   │           │   ├── RecipeAllergensResource.php
│   │           │   ├── RecipeCompletenessResource.php
│   │           │   ├── RecipeIngredientResource.php
│   │           │   ├── RecipeNutritionResource.php
│   │           │   ├── RecipeResource.php
│   │           │   └── RecipeVersionResource.php
│   │           ├── HealthProfile/
│   │           │   ├── HealthObservationResource.php
│   │           │   ├── HealthObservationTrendResource.php
│   │           │   ├── NutritionProfileResource.php
│   │           │   ├── ProfileMetricsResource.php
│   │           │   ├── UserFoodPreferenceResource.php
│   │           │   └── UserHealthConditionResource.php
│   │           ├── IdentityAccess/
│   │           │   ├── AccountResource.php
│   │           │   ├── LoginResource.php
│   │           │   ├── MemberDataExportResource.php
│   │           │   ├── PasswordChangeResource.php
│   │           │   ├── RegisterMemberResource.php
│   │           │   ├── ResendContactVerificationResource.php
│   │           │   ├── RotateTokenResource.php
│   │           │   └── TeamAccountResource.php
│   │           ├── MedicalContent/
│   │           │   ├── ApplicableGuidanceResource.php
│   │           │   ├── DiseaseStageResource.php
│   │           │   ├── HealthConditionResource.php
│   │           │   ├── HealthIndicatorResource.php
│   │           │   ├── IndicatorCriterionResource.php
│   │           │   ├── IndicatorCriterionSimulationResource.php
│   │           │   ├── NutrientCriterionResource.php
│   │           │   └── NutrientCriterionSimulationResource.php
│   │           ├── NutritionLibrary/
│   │           │   ├── ImageDiscoveryResource.php
│   │           │   ├── LibraryAllergenResource.php
│   │           │   ├── LibraryDishResource.php
│   │           │   ├── LibraryFoodGroupResource.php
│   │           │   ├── LibraryFoodItemNutritionResource.php
│   │           │   ├── LibraryFoodItemResource.php
│   │           │   ├── LibraryHealthConditionResource.php
│   │           │   ├── LibraryHealthIndicatorResource.php
│   │           │   ├── LibraryNutrientResource.php
│   │           │   ├── LibraryRecipeResource.php
│   │           │   ├── LibraryRecipeScaleResource.php
│   │           │   ├── LibraryReleaseMetadataResource.php
│   │           │   ├── LibraryUnitResource.php
│   │           │   ├── RecommendationResource.php
│   │           │   ├── ReferenceBundleResource.php
│   │           │   ├── ReferenceDeltaResource.php
│   │           │   └── ReferenceManifestResource.php
│   │           ├── PlanAdherence/
│   │           │   ├── ActualIntakeResource.php
│   │           │   ├── ConsumptionHistoryResource.php
│   │           │   ├── DailyAdherenceResource.php
│   │           │   ├── ItemConsumptionResource.php
│   │           │   ├── MeasurementProgressResource.php
│   │           │   ├── PeriodicSummaryResource.php
│   │           │   ├── PlanFeedbackResource.php
│   │           │   ├── PlannedVsActualResource.php
│   │           │   ├── ReevaluationSuggestionResource.php
│   │           │   ├── RepeatedDeviationsResource.php
│   │           │   ├── TodayMealsResource.php
│   │           │   ├── UnplannedIntakeResource.php
│   │           │   ├── UsabilityFeedbackResource.php
│   │           │   └── WeeklyAdherenceResource.php
│   │           ├── Shared/
│   │           │   ├── ApiResource.php   # base resource: envelope, locale-aware names, canonical values + display formatting (NFR-USE-02,04)
│   │           │   ├── ErrorResource.php   # NFR-USE-03
│   │           │   ├── NutritionTotalsResource.php   # CAL-09 unknown vs zero, completeness flag
│   │           │   └── PaginatedCollection.php   # NFR-PER-02
│   │           ├── Synchronization/
│   │           │   ├── SyncConflictResource.php
│   │           │   ├── SyncOperationResource.php
│   │           │   └── SyncPushResource.php
│   │           └── System/
│   │               └── VersionResource.php
│   ├── Jobs/
│   │   ├── Administration/
│   │   │   ├── ExportReferenceDataJob.php   # ADM-05 (phase 2)
│   │   │   └── RunBackupJob.php   # ADM-04 (phase 2)
│   │   ├── ContentGovernance/
│   │   │   ├── ExportAuditEventsJob.php   # AUD-06 (phase 2)
│   │   │   ├── ImportReleaseBatchJob.php   # REL-04;NFR-PER-03
│   │   │   ├── PublishReleaseJob.php   # REL-08
│   │   │   └── ValidateReleaseJob.php   # REL-05
│   │   ├── DietPlan/
│   │   │   ├── GeneratePlanJob.php   # GEN-09;NFR-PER-03
│   │   │   └── GeneratePlanPdfJob.php   # PLN-09
│   │   ├── IdentityAccess/
│   │   │   └── ProcessAccountClosureJob.php   # AUTH-11 (phase 2)
│   │   ├── NutritionLibrary/
│   │   │   └── BuildReferenceBundleJob.php   # MOB-02
│   │   └── Synchronization/
│   │       └── ProcessClientOperationJob.php   # MOB-06
│   ├── Listeners/
│   │   ├── ContentGovernance/
│   │   │   └── RecordReleaseAuditListener.php   # AUD-01
│   │   ├── DietPlan/
│   │   │   └── MarkPlansStaleListener.php   # PLN-08
│   │   ├── IdentityAccess/
│   │   │   ├── RevokeAccessTokensListener.php   # AUTH-10
│   │   │   └── SendContactVerificationListener.php   # AUTH-02
│   │   └── NutritionLibrary/
│   │       ├── InvalidateLibraryCacheListener.php   # NFR-PER-02
│   │       └── RebuildReferenceBundleListener.php   # MOB-02,03
│   ├── Logging/
│   │   └── RedactSensitiveDataProcessor.php   # NFR-MNT-05; NFR-SEC-05
│   ├── Mail/
│   │   └── .gitkeep   # intentionally empty: API-only
│   ├── Models/
│   │   ├── Administration/
│   │   │   ├── BackupRun.php   # table backup_runs  [EXT]
│   │   │   ├── PlanQualityReview.php   # table plan_quality_reviews  [EXT]
│   │   │   └── SystemSetting.php   # table system_settings  [EXT]
│   │   ├── Concerns/
│   │   │   ├── BelongsToMember.php   # NFR-SEC-03
│   │   │   ├── GuardsPublishedRelease.php   # DAT-04
│   │   │   ├── HasActiveScope.php   # is_active scope; REF-07
│   │   │   ├── HasClientUuid.php   # MOB-14
│   │   │   └── RecordsAudit.php   # AUD-01
│   │   ├── ContentGovernance/
│   │   │   ├── DataAuditEvent.php   # table data_audit_events
│   │   │   ├── DataRelease.php   # table data_releases
│   │   │   ├── DataReleaseImport.php   # table data_release_imports  [EXT]
│   │   │   ├── DataReleaseValidationIssue.php   # table data_release_validation_issues  [EXT]
│   │   │   └── DataSource.php   # table data_sources
│   │   ├── DietPlan/
│   │   │   ├── NutritionPlan.php   # table nutrition_plans
│   │   │   ├── PlanAppliedCriterion.php   # table plan_applied_criteria
│   │   │   ├── PlanMeal.php   # table plan_meals
│   │   │   ├── PlanMealItem.php   # table plan_meal_items
│   │   │   └── PlanSnapshot.php   # table plan_snapshots  [EXT]
│   │   ├── FoodCatalog/
│   │   │   ├── Allergen.php   # table allergens
│   │   │   ├── Dish.php   # table dishes
│   │   │   ├── FoodAllergen.php   # table food_allergens
│   │   │   ├── FoodGroup.php   # table food_groups
│   │   │   ├── FoodItem.php   # table food_items
│   │   │   ├── FoodNutrientValue.php   # table food_nutrient_values
│   │   │   ├── FoodPortion.php   # table food_portions
│   │   │   ├── MeasurementUnit.php   # table measurement_units
│   │   │   ├── Nutrient.php   # table nutrients
│   │   │   ├── Recipe.php   # table recipes
│   │   │   └── RecipeIngredient.php   # table recipe_ingredients
│   │   ├── HealthProfile/
│   │   │   ├── HealthObservation.php   # table health_observations
│   │   │   ├── NutritionProfile.php   # table nutrition_profiles
│   │   │   ├── UserFoodPreference.php   # table user_food_preferences
│   │   │   └── UserHealthCondition.php   # table user_health_conditions
│   │   ├── IdentityAccess/
│   │   │   ├── ContactVerification.php   # table contact_verifications  [EXT]
│   │   │   └── User.php   # table app_users
│   │   ├── MedicalContent/
│   │   │   ├── DiseaseStage.php   # table disease_stages
│   │   │   ├── HealthCondition.php   # table health_conditions
│   │   │   ├── HealthIndicator.php   # table health_indicators
│   │   │   ├── IndicatorCriterion.php   # table indicator_criteria
│   │   │   └── NutrientCriterion.php   # table nutrient_criteria
│   │   ├── PlanAdherence/
│   │   │   ├── ConsumptionRevision.php   # table plan_meal_item_revisions  [EXT]
│   │   │   ├── PlanFeedback.php   # table plan_feedback  [EXT]
│   │   │   ├── UnplannedIntake.php   # table unplanned_intakes  [EXT]
│   │   │   └── UsabilityFeedback.php   # table usability_feedback  [EXT]
│   │   └── Synchronization/
│   │       └── SyncOperation.php   # table sync_operations  [EXT]
│   ├── Notifications/
│   │   ├── ContactVerificationNotification.php   # AUTH-02
│   │   └── PasswordResetNotification.php   # AUTH-04
│   ├── Observers/
│   │   ├── DataAuditEventObserver.php   # DAT-05 append-only
│   │   └── ProfileChangeObserver.php   # dispatches ProfileChanged → PLN-08
│   ├── Policies/
│   │   ├── Administration/
│   │   │   ├── BackupRunPolicy.php   # AUTH-08
│   │   │   ├── PlanQualityReviewPolicy.php   # AUTH-08
│   │   │   └── SystemSettingPolicy.php   # AUTH-08
│   │   ├── ContentGovernance/
│   │   │   ├── DataAuditEventPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── DataReleaseImportPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── DataReleasePolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   └── DataSourcePolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   ├── DietPlan/
│   │   │   ├── NutritionPlanPolicy.php   # NFR-SEC-03 ownership
│   │   │   └── PlanSnapshotPolicy.php   # NFR-SEC-03 ownership
│   │   ├── FoodCatalog/
│   │   │   ├── AllergenPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── DishPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── FoodGroupPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── FoodItemPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── MeasurementUnitPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── NutrientPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   └── RecipePolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   ├── HealthProfile/
│   │   │   ├── HealthObservationPolicy.php   # NFR-SEC-03 ownership
│   │   │   ├── NutritionProfilePolicy.php   # NFR-SEC-03 ownership
│   │   │   ├── UserFoodPreferencePolicy.php   # NFR-SEC-03 ownership
│   │   │   └── UserHealthConditionPolicy.php   # NFR-SEC-03 ownership
│   │   ├── IdentityAccess/
│   │   │   ├── ContactVerificationPolicy.php   # AUTH-08
│   │   │   └── UserPolicy.php   # AUTH-08
│   │   ├── MedicalContent/
│   │   │   ├── DiseaseStagePolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── HealthConditionPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── HealthIndicatorPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   ├── IndicatorCriterionPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   │   └── NutrientCriterionPolicy.php   # AUTH-08 role + AUTH-09 separation of duties
│   │   ├── PlanAdherence/
│   │   │   ├── PlanFeedbackPolicy.php   # NFR-SEC-03 ownership
│   │   │   ├── UnplannedIntakePolicy.php   # NFR-SEC-03 ownership
│   │   │   └── UsabilityFeedbackPolicy.php   # NFR-SEC-03 ownership
│   │   └── Synchronization/
│   │       └── SyncOperationPolicy.php   # NFR-SEC-03 ownership
│   ├── Providers/
│   │   ├── AppServiceProvider.php
│   │   ├── AuthServiceProvider.php
│   │   ├── CalculationServiceProvider.php
│   │   ├── EventServiceProvider.php
│   │   └── RateLimitServiceProvider.php
│   ├── Rules/
│   │   ├── ArabicNameRequiredRule.php   # REF-08
│   │   ├── ClientUuidRule.php   # MOB-14
│   │   ├── CriterionRangeConsistencyRule.php   # STD-07
│   │   ├── NoCircularFoodGroupRule.php   # REF-03
│   │   ├── PlanDateRangeRule.php   # PLN-01
│   │   ├── SingleDefaultPortionRule.php   # FOOD-06
│   │   ├── UnitMatchesDimensionRule.php   # REF-01;PRO-09
│   │   ├── ValidApplicabilityConditionsRule.php   # STD-06
│   │   ├── ValidPhoneNumberRule.php   # AUTH-01
│   │   └── ValueWithinIndicatorRangeRule.php   # PRO-09
│   ├── Services/
│   │   ├── Adherence/
│   │   │   ├── AdherenceIndexCalculator.php   # PRG-01
│   │   │   ├── ConsumptionRevisionRecorder.php   # TRK-08
│   │   │   ├── DataCompletenessEvaluator.php   # PRG-03
│   │   │   ├── DeviationAnalyzer.php   # PRG-02,03
│   │   │   ├── MeasurementProgressEvaluator.php   # PRG-05
│   │   │   ├── PeriodicSummaryBuilder.php   # PRG-06
│   │   │   └── ReevaluationAdvisor.php   # PRG-04
│   │   ├── Administration/
│   │   │   ├── Evaluation/
│   │   │   │   ├── CalculationEvaluator.php   # EVL-01
│   │   │   │   ├── CriteriaEvaluator.php   # EVL-02
│   │   │   │   ├── EvaluationReportBuilder.php   # EVL-05
│   │   │   │   └── PlanQualityEvaluator.php   # EVL-03
│   │   │   ├── BackupManager.php   # ADM-04 (phase 2)
│   │   │   ├── DashboardMetrics.php   # ADM-01
│   │   │   ├── DataQualityAnalyzer.php   # ADM-02
│   │   │   ├── ReferenceDataExporter.php   # ADM-05 (phase 2)
│   │   │   └── SettingsRepository.php   # ADM-03
│   │   ├── Calculation/
│   │   │   ├── ValueObjects/
│   │   │   │   ├── CalculationBasis.php   # immutable value object; CAL-09,10
│   │   │   │   ├── Completeness.php   # immutable value object; CAL-09,10
│   │   │   │   ├── NutrientAmount.php   # immutable value object; CAL-09,10
│   │   │   │   ├── NutritionTotals.php   # immutable value object; CAL-09,10
│   │   │   │   └── Quantity.php   # immutable value object; CAL-09,10
│   │   │   ├── CalculationSpecVersion.php   # CAL-10;MOB-13
│   │   │   ├── CompletenessTracker.php   # CAL-09
│   │   │   ├── DecimalMath.php   # CAL-10
│   │   │   ├── EdiblePortionAdjuster.php   # CAL-03
│   │   │   ├── EnergyContributionCalculator.php   # CAL-07
│   │   │   ├── FoodGroupBalanceCalculator.php   # CAL-08
│   │   │   ├── IngredientWeightResolver.php   # REC-04
│   │   │   ├── NutrientAmountCalculator.php   # CAL-04
│   │   │   ├── NutritionAggregator.php   # CAL-05
│   │   │   ├── NutritionTargetResolver.php   # CAL-11;GEN-02
│   │   │   ├── NutritionValueSelector.php   # CAL-04;REC-06
│   │   │   ├── PlanSnapshotBuilder.php   # CAL-12
│   │   │   ├── PortionResolver.php   # CAL-02
│   │   │   ├── RecipeAllergenResolver.php   # REC-07
│   │   │   ├── RecipeNutritionCalculator.php   # REC-05,06
│   │   │   ├── RecipeScaler.php   # REC-12
│   │   │   ├── RoundingPolicy.php   # CAL-10
│   │   │   ├── TargetComparator.php   # CAL-06
│   │   │   └── UnitConverter.php   # CAL-01
│   │   ├── Criteria/
│   │   │   ├── ApplicableCriteriaResolver.php   # STD-11
│   │   │   ├── ConditionEvaluator.php   # STD-06,12
│   │   │   ├── ConditionsAggregator.php   # STD-12
│   │   │   ├── ConflictDetector.php   # STD-13
│   │   │   ├── CriterionConsistencyValidator.php   # STD-07
│   │   │   ├── CriterionSimulator.php   # STD-15
│   │   │   └── GuidancePresenter.php   # STD-14
│   │   ├── Identity/
│   │   │   ├── AccountRetentionService.php   # AUTH-11;NFR-SEC-06
│   │   │   ├── ContactVerifier.php   # AUTH-02
│   │   │   ├── PasswordPolicy.php   # AUTH-01,04
│   │   │   └── TokenManager.php   # AUTH-10
│   │   ├── PlanGeneration/
│   │   │   ├── Stages/
│   │   │   │   ├── AllergenExclusionStage.php   # GEN-04
│   │   │   │   ├── BuildCandidatePoolStage.php   # GEN-03
│   │   │   │   ├── CollectInputsStage.php   # GEN-01
│   │   │   │   ├── ComplianceCheckStage.php   # GEN-10,11
│   │   │   │   ├── ExplanationStage.php   # GEN-12
│   │   │   │   ├── MealDistributionStage.php   # GEN-06
│   │   │   │   ├── PreferenceRankingStage.php   # GEN-05
│   │   │   │   ├── ResolveTargetsStage.php   # GEN-02
│   │   │   │   ├── SelectionStage.php   # GEN-07,08
│   │   │   │   └── SnapshotStage.php   # GEN-13;CAL-12
│   │   │   ├── AlgorithmVersion.php   # GEN-13
│   │   │   ├── GenerationContext.php
│   │   │   ├── GenerationPipeline.php   # GEN-01..13
│   │   │   ├── GenerationResult.php
│   │   │   ├── InfeasibilityDiagnoser.php   # GEN-15
│   │   │   └── VarietyScorer.php   # GEN-08
│   │   ├── Plans/
│   │   │   ├── ActivePlanLock.php   # PLN-05; DB transaction + row lock
│   │   │   ├── PlanDuplicator.php   # PLN-06
│   │   │   ├── PlanPdfRenderer.php   # PLN-09
│   │   │   ├── PlanStalenessDetector.php   # PLN-08
│   │   │   ├── PlanStatusStateMachine.php   # PLN-04
│   │   │   └── PlanViewBuilder.php   # PLN-07
│   │   ├── Profile/
│   │   │   ├── AgeCalculator.php   # PRO-08
│   │   │   ├── AllergyConstraintBuilder.php   # PRO-11;GEN-04
│   │   │   ├── BmiCalculator.php   # PRO-08
│   │   │   ├── BmiInterpreter.php   # PRO-08
│   │   │   └── ObservationValueValidator.php   # PRO-09
│   │   ├── Releases/
│   │   │   ├── Parsers/
│   │   │   │   ├── CsvImportParser.php   # REL-04
│   │   │   │   ├── JsonImportParser.php   # REL-04
│   │   │   │   └── XlsxImportParser.php   # REL-04
│   │   │   ├── Validators/
│   │   │   │   ├── DuplicateValidator.php   # REL-05
│   │   │   │   ├── RangeValidator.php   # REL-05
│   │   │   │   ├── RelationConsistencyValidator.php   # REL-05
│   │   │   │   ├── RequiredFieldValidator.php   # REL-05
│   │   │   │   └── UnitValidator.php   # REL-05
│   │   │   ├── AuditRecorder.php   # AUD-01
│   │   │   ├── ReleaseAuthorshipResolver.php   # AUTH-09 (derived from audit events)
│   │   │   ├── ReleaseComparator.php   # REL-11
│   │   │   ├── ReleaseImmutabilityGuard.php   # DAT-04
│   │   │   ├── ReleaseImporter.php   # REL-04
│   │   │   ├── ReleasePublisher.php   # REL-08;NFR-REL-03 atomic
│   │   │   ├── ReleaseStateMachine.php   # REL status transitions
│   │   │   └── ReleaseValidator.php   # REL-05
│   │   ├── Search/
│   │   │   ├── ArabicTextNormalizer.php   # FOOD-10
│   │   │   ├── FoodSearchService.php   # FOOD-10;NFR-PER-02
│   │   │   └── RecipeSearchService.php   # REC-11
│   │   └── Sync/
│   │       ├── Handlers/
│   │       │   ├── ConsumptionOperationHandler.php   # MOB-06
│   │       │   ├── ObservationOperationHandler.php   # MOB-06
│   │       │   ├── PlanNoteOperationHandler.php   # MOB-06
│   │       │   ├── PreferenceOperationHandler.php   # MOB-06
│   │       │   └── ProfileOperationHandler.php   # MOB-06
│   │       ├── Resolvers/
│   │       │   ├── ClientWinsResolver.php   # MOB-07
│   │       │   ├── ManualResolutionResolver.php   # MOB-07
│   │       │   ├── MergeResolver.php   # MOB-07
│   │       │   └── ServerWinsResolver.php   # MOB-07
│   │       ├── BundleChecksum.php   # MOB-03
│   │       ├── ClientCompatibilityChecker.php   # MOB-10
│   │       ├── ClientOperationRouter.php   # MOB-06
│   │       ├── ConflictPolicyRegistry.php   # MOB-07
│   │       ├── IdempotencyGuard.php   # MOB-14;NFR-REL-03
│   │       ├── ReferenceBundleBuilder.php   # MOB-02
│   │       └── ReferenceDeltaBuilder.php   # MOB-03
│   └── Support/
│       ├── Authorization/
│       │   ├── PermissionGate.php   # AUTH-08
│       │   └── RolePermissionMap.php   # role → permission matrix; AUTH-08
│       ├── Clock.php   # injectable clock for deterministic tests
│       ├── ErrorCode.php   # stable machine-readable error catalogue; NFR-USE-03
│       └── Pagination.php   # NFR-PER-02
├── bootstrap/
│   └── app.php   # middleware aliases, route groups, exception renderer
├── config/
│   ├── app.php
│   ├── auth.php   # framework config (customised)
│   ├── backup.php   # RPO/RTO, encryption, retention (NFR-REL-01)
│   ├── cache.php
│   ├── compatibility.php   # min/max client versions vs API (MOB-10; NFR-COMP-01)
│   ├── cors.php
│   ├── database.php   # framework config (customised)
│   ├── filesystems.php
│   ├── logging.php   # framework config (customised)
│   ├── nutrition.php   # calculation precision, rounding policy, tolerances, algorithm version (CAL-10, GEN-13)
│   ├── privacy.php   # retention, export and closure policy (NFR-SEC-06)
│   ├── queue.php
│   ├── releases.php   # import limits, validation thresholds, state transitions (REL)
│   ├── roles.php   # permission matrix source (AUTH-08)
│   ├── sanctum.php   # framework config (customised)
│   └── sync.php   # conflict policy per record type, bundle chunk size, idempotency TTL (MOB-07, NFR-REL-03)
├── database/
│   ├── factories/
│   │   ├── Administration/
│   │   │   ├── BackupRunFactory.php
│   │   │   ├── PlanQualityReviewFactory.php
│   │   │   └── SystemSettingFactory.php
│   │   ├── ContentGovernance/
│   │   │   ├── DataAuditEventFactory.php
│   │   │   ├── DataReleaseFactory.php
│   │   │   ├── DataReleaseImportFactory.php
│   │   │   ├── DataReleaseValidationIssueFactory.php
│   │   │   └── DataSourceFactory.php
│   │   ├── DietPlan/
│   │   │   ├── NutritionPlanFactory.php
│   │   │   ├── PlanAppliedCriterionFactory.php
│   │   │   ├── PlanMealFactory.php
│   │   │   ├── PlanMealItemFactory.php
│   │   │   └── PlanSnapshotFactory.php
│   │   ├── FoodCatalog/
│   │   │   ├── AllergenFactory.php
│   │   │   ├── DishFactory.php
│   │   │   ├── FoodAllergenFactory.php
│   │   │   ├── FoodGroupFactory.php
│   │   │   ├── FoodItemFactory.php
│   │   │   ├── FoodNutrientValueFactory.php
│   │   │   ├── FoodPortionFactory.php
│   │   │   ├── MeasurementUnitFactory.php
│   │   │   ├── NutrientFactory.php
│   │   │   ├── RecipeFactory.php
│   │   │   └── RecipeIngredientFactory.php
│   │   ├── HealthProfile/
│   │   │   ├── HealthObservationFactory.php
│   │   │   ├── NutritionProfileFactory.php
│   │   │   ├── UserFoodPreferenceFactory.php
│   │   │   └── UserHealthConditionFactory.php
│   │   ├── IdentityAccess/
│   │   │   ├── ContactVerificationFactory.php
│   │   │   └── UserFactory.php
│   │   ├── MedicalContent/
│   │   │   ├── DiseaseStageFactory.php
│   │   │   ├── HealthConditionFactory.php
│   │   │   ├── HealthIndicatorFactory.php
│   │   │   ├── IndicatorCriterionFactory.php
│   │   │   └── NutrientCriterionFactory.php
│   │   ├── PlanAdherence/
│   │   │   ├── ConsumptionRevisionFactory.php
│   │   │   ├── PlanFeedbackFactory.php
│   │   │   ├── UnplannedIntakeFactory.php
│   │   │   └── UsabilityFeedbackFactory.php
│   │   └── Synchronization/
│   │       └── SyncOperationFactory.php
│   ├── migrations/
│   │   ├── 0001_01_01_000001_create_personal_access_tokens_table.php   # framework infrastructure
│   │   ├── 0001_01_01_000002_create_jobs_table.php   # framework infrastructure
│   │   ├── 0001_01_01_000003_create_job_batches_table.php   # framework infrastructure
│   │   ├── 0001_01_01_000004_create_failed_jobs_table.php   # framework infrastructure
│   │   ├── 0001_01_01_000005_create_cache_table.php   # framework infrastructure
│   │   ├── 0001_01_01_000006_create_cache_locks_table.php   # framework infrastructure
│   │   ├── 2026_12_01_000010_create_app_users_table.php   # schema v1.9
│   │   ├── 2026_12_01_000020_create_measurement_units_table.php   # schema v1.9
│   │   ├── 2026_12_01_000030_create_data_sources_table.php   # schema v1.9
│   │   ├── 2026_12_01_000040_create_data_releases_table.php   # schema v1.9; FK→ data_sources
│   │   ├── 2026_12_01_000050_create_nutrition_profiles_table.php   # schema v1.9; FK→ app_users
│   │   ├── 2026_12_01_000060_create_health_conditions_table.php   # schema v1.9
│   │   ├── 2026_12_01_000070_create_user_health_conditions_table.php   # schema v1.9; FK→ app_users, health_conditions
│   │   ├── 2026_12_01_000080_create_health_indicators_table.php   # schema v1.9; FK→ measurement_units
│   │   ├── 2026_12_01_000090_create_health_observations_table.php   # schema v1.9; FK→ app_users, health_indicators, measurement_units
│   │   ├── 2026_12_01_000100_create_food_groups_table.php   # schema v1.9
│   │   ├── 2026_12_01_000110_create_food_items_table.php   # schema v1.9; FK→ data_releases, food_groups
│   │   ├── 2026_12_01_000120_create_nutrients_table.php   # schema v1.9; FK→ measurement_units
│   │   ├── 2026_12_01_000130_create_food_nutrient_values_table.php   # schema v1.9; FK→ data_releases, food_items, nutrients
│   │   ├── 2026_12_01_000140_create_food_portions_table.php   # schema v1.9; FK→ data_releases, food_items, measurement_units
│   │   ├── 2026_12_01_000150_create_dishes_table.php   # schema v1.9
│   │   ├── 2026_12_01_000160_create_recipes_table.php   # schema v1.9; FK→ data_releases, dishes
│   │   ├── 2026_12_01_000170_create_recipe_ingredients_table.php   # schema v1.9; FK→ food_items, measurement_units, recipes
│   │   ├── 2026_12_01_000180_create_data_audit_events_table.php   # schema v1.9; FK→ app_users, data_releases
│   │   ├── 2026_12_01_000190_create_user_food_preferences_table.php   # schema v1.9; FK→ app_users, dishes, food_items
│   │   ├── 2026_12_01_000200_create_allergens_table.php   # schema v1.9
│   │   ├── 2026_12_01_000210_create_food_allergens_table.php   # schema v1.9; FK→ allergens, data_releases, food_items
│   │   ├── 2026_12_01_000220_create_nutrition_plans_table.php   # schema v1.9; FK→ app_users
│   │   ├── 2026_12_01_000230_create_plan_meals_table.php   # schema v1.9; FK→ nutrition_plans
│   │   ├── 2026_12_01_000240_create_plan_meal_items_table.php   # schema v1.9; FK→ food_items, measurement_units, plan_meals, recipes
│   │   ├── 2026_12_01_000250_create_disease_stages_table.php   # schema v1.9; FK→ data_sources, health_conditions
│   │   ├── 2026_12_01_000255_add_deferred_foreign_keys_to_user_health_conditions_table.php   # schema v1.9 ALTER TABLE: (allergen_id)→allergens, (disease_stage_id, health_condition_id)→disease_stages; must run after both
│   │   ├── 2026_12_01_000260_create_nutrient_criteria_table.php   # schema v1.9; FK→ data_releases, disease_stages, health_conditions, measurement_units, nutrients
│   │   ├── 2026_12_01_000270_create_indicator_criteria_table.php   # schema v1.9; FK→ data_releases, disease_stages, health_conditions, health_indicators, measurement_units
│   │   ├── 2026_12_01_000280_create_plan_applied_criteria_table.php   # schema v1.9; FK→ indicator_criteria, nutrient_criteria, nutrition_plans
│   │   ├── 2026_12_01_000290_create_contact_verifications_table.php   # [EXT] AUTH-02,04
│   │   ├── 2026_12_01_000300_create_data_release_imports_table.php   # [EXT] REL-04;NFR-PER-03
│   │   ├── 2026_12_01_000310_create_data_release_validation_issues_table.php   # [EXT] REL-05
│   │   ├── 2026_12_01_000320_create_plan_snapshots_table.php   # [EXT] CAL-12;GEN-10,12,13;PLN-08
│   │   ├── 2026_12_01_000330_create_plan_meal_item_revisions_table.php   # [EXT] TRK-08
│   │   ├── 2026_12_01_000340_create_unplanned_intakes_table.php   # [EXT] TRK-05 (phase 2)
│   │   ├── 2026_12_01_000350_create_plan_feedback_table.php   # [EXT] PRG-07
│   │   ├── 2026_12_01_000360_create_usability_feedback_table.php   # [EXT] EVL-04 (phase 2)
│   │   ├── 2026_12_01_000370_create_sync_operations_table.php   # [EXT] MOB-06,07,14;NFR-REL-02,03
│   │   ├── 2026_12_01_000380_create_system_settings_table.php   # [EXT] ADM-03
│   │   ├── 2026_12_01_000390_create_plan_quality_reviews_table.php   # [EXT] EVL-03
│   │   └── 2026_12_01_000400_create_backup_runs_table.php   # [EXT] ADM-04;NFR-REL-01
│   └── seeders/
│       ├── bootstrap/
│       │   ├── InitialAdministratorSeeder.php
│       │   └── SystemSettingSeeder.php
│       ├── demo/
│       │   └── DemoDataSeeder.php   # local/demo only; never run in production
│       ├── reference/
│       │   ├── AllergenSeeder.php
│       │   ├── DiseaseStageSeeder.php
│       │   ├── FoodGroupSeeder.php
│       │   ├── HealthConditionSeeder.php
│       │   ├── HealthIndicatorSeeder.php
│       │   ├── MeasurementUnitSeeder.php
│       │   ├── NutrientSeeder.php
│       │   └── README.md   # unit/nutrient codes and sources for seed data
│       └── DatabaseSeeder.php
├── docs/
│   ├── adr/
│   │   ├── 0001-modular-monolith.md
│   │   ├── 0002-actions-over-fat-controllers.md
│   │   ├── 0003-release-immutability.md   # DAT-04
│   │   ├── 0004-separation-of-duties-derivation.md   # AUTH-09
│   │   ├── 0005-deterministic-calculation.md   # CAL-10
│   │   ├── 0006-sync-idempotency-and-conflicts.md   # MOB-06,07,14
│   │   └── 0007-token-auth-sanctum.md   # AUTH-10
│   ├── api/
│   │   ├── error-codes.md   # NFR-USE-03
│   │   ├── openapi.yaml   # NFR-MNT-02
│   │   └── sync-protocol.md   # MOB-06,07
│   ├── architecture/
│   │   ├── conventions.md   # naming, layering, error codes, transactions
│   │   ├── module-map.md   # module ↔ C3 component ↔ tables ↔ requirements
│   │   └── overview.md   # C3 mapping, module boundaries, dependency rules
│   ├── db/
│   │   ├── erd.mmd
│   │   └── schema-v1.9.md   # source of truth + EXT tables
│   ├── runbooks/
│   │   ├── backup-restore.md   # ADM-04; NFR-REL-01
│   │   ├── incident-response.md
│   │   └── release-publish.md   # REL-08,12
│   ├── security/
│   │   ├── data-protection.md   # NFR-SEC-04,06
│   │   └── threat-model.md
│   ├── calculation-spec.md   # CAL-10; MOB-13 shared spec
│   ├── compatibility.md   # NFR-COMP-01
│   ├── generation-algorithm.md   # GEN-13 version history
│   └── traceability.md   # requirement → action/controller/test (generated)
├── docker/
│   ├── mysql/
│   │   └── my.cnf   # utf8mb4 / utf8mb4_unicode_ci (DAT-01)
│   ├── nginx/
│   │   └── default.conf   # TLS termination notes (NFR-SEC-01)
│   └── php/
│       └── Dockerfile
├── lang/
│   ├── ar/
│   │   ├── enums.php   # display names; stored values never translated (NFR-USE-01)
│   │   ├── errors.php   # NFR-USE-03
│   │   ├── messages.php   # NFR-USE-01 Arabic-first
│   │   └── validation.php
│   └── en/
│       ├── enums.php
│       ├── errors.php   # NFR-USE-03
│       ├── messages.php   # NFR-USE-01
│       └── validation.php
├── public/
│   └── index.php
├── routes/
│   ├── api/
│   │   └── v1/
│   │       ├── member/
│   │       │   ├── adherence.php   # 23 routes
│   │       │   ├── guidance.php   # 1 routes
│   │       │   ├── library.php   # 19 routes
│   │       │   ├── plans.php   # 31 routes
│   │       │   ├── profile.php   # 15 routes
│   │       │   └── sync.php   # 5 routes
│   │       ├── staff/
│   │       │   ├── administration.php   # 13 routes
│   │       │   ├── audit.php   # 3 routes
│   │       │   ├── criteria.php   # 18 routes
│   │       │   ├── food-catalog.php   # 24 routes
│   │       │   ├── governance.php   # 20 routes
│   │       │   ├── medical-content.php   # 16 routes
│   │       │   ├── recipes.php   # 24 routes
│   │       │   ├── reference.php   # 25 routes
│   │       │   └── team.php   # 7 routes
│   │       ├── README.md   # audience map: public | account | member/* | staff/*; URI and naming rules
│   │       ├── account.php   # 7 routes
│   │       └── public.php   # 7 routes
│   ├── api.php   # loader: mounts v1 groups with middleware stacks
│   └── console.php   # schedules: stale-plan scan, verification purge, backups, sync pruning
├── storage/
│   └── app/
│       ├── backups/
│       │   └── .gitignore   # ADM-04 encrypted dumps never committed (phase 2)
│       └── exports/
│           └── .gitignore
├── tests/
│   ├── Architecture/
│   │   ├── ActionsContractTest.php   # single public execute()
│   │   ├── ControllersAreThinTest.php   # no DB, no business rules
│   │   ├── LayeringTest.php   # controllers→actions→services→models only
│   │   ├── NamingConventionsTest.php   # Action/Request/Resource/Policy suffixes
│   │   └── NoDebugCallsTest.php
│   ├── Contract/
│   │   └── OpenApiContractTest.php   # NFR-MNT-02: responses match docs/api/openapi.yaml
│   ├── Database/
│   │   ├── Schema/
│   │   │   ├── AdministrationSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── ContentGovernanceSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── DietPlanSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── FoodCatalogSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── HealthProfileSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── IdentityAccessSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── MedicalContentSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── NutritionLibrarySchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   ├── PlanAdherenceSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   │   └── SynchronizationSchemaTest.php   # CHECK / FK / UNIQUE / generated-column behaviour
│   │   ├── AuditAppendOnlyTest.php   # DAT-05
│   │   ├── CharsetCollationTest.php   # DAT-01,02
│   │   ├── ConcurrentActivePlanTest.php   # PLN-05; DAT-07
│   │   ├── MigrationOrderTest.php   # FK dependency order incl. deferred FK migration
│   │   ├── MigrationRollbackTest.php   # DAT-06 repeatable
│   │   ├── PublishedImmutabilityTest.php   # DAT-04
│   │   ├── SchemaParityTest.php   # migrated DB == nutrition_platform_schema_v1_9_final.sql (+EXT tables); DAT-03 integrity
│   │   └── TransactionAtomicityTest.php   # DAT-07; NFR-REL-03
│   ├── Evaluation/
│   │   ├── CalculationAccuracyEvaluationTest.php   # EVL-01
│   │   ├── CalculationDeterminismTest.php   # CAL-10
│   │   ├── CriteriaApplicationEvaluationTest.php   # EVL-02
│   │   ├── ParityVectorsTest.php   # MOB-13
│   │   └── PlanAllergenSafetyEvaluationTest.php   # GEN-04; PRO-11
│   ├── Feature/
│   │   ├── Api/
│   │   │   └── V1/
│   │   │       ├── Account/
│   │   │       │   └── IdentityAccess/
│   │   │       │       ├── AccountClosureRequestControllerTest.php
│   │   │       │       ├── AccountControllerTest.php
│   │   │       │       ├── LogoutControllerTest.php
│   │   │       │       ├── MemberDataExportControllerTest.php
│   │   │       │       ├── PasswordChangeControllerTest.php
│   │   │       │       └── RotateTokenControllerTest.php
│   │   │       ├── Member/
│   │   │       │   ├── DietPlan/
│   │   │       │   │   ├── NutritionPlanControllerTest.php
│   │   │       │   │   ├── PlanActivationControllerTest.php
│   │   │       │   │   ├── PlanArchiveControllerTest.php
│   │   │       │   │   ├── PlanCompletionControllerTest.php
│   │   │       │   │   ├── PlanComplianceReportControllerTest.php
│   │   │       │   │   ├── PlanDayViewControllerTest.php
│   │   │       │   │   ├── PlanDuplicateControllerTest.php
│   │   │       │   │   ├── PlanExportControllerTest.php
│   │   │       │   │   ├── PlanGenerationControllerTest.php
│   │   │       │   │   ├── PlanGenerationReportControllerTest.php
│   │   │       │   │   ├── PlanMealControllerTest.php
│   │   │       │   │   ├── PlanMealItemControllerTest.php
│   │   │       │   │   ├── PlanMealItemSubstitutionControllerTest.php
│   │   │       │   │   ├── PlanMealOrderControllerTest.php
│   │   │       │   │   ├── PlanPauseControllerTest.php
│   │   │       │   │   ├── PlanRecalculationControllerTest.php
│   │   │       │   │   ├── PlanResumeControllerTest.php
│   │   │       │   │   ├── PlanStalenessControllerTest.php
│   │   │       │   │   └── PlanWeekViewControllerTest.php
│   │   │       │   ├── HealthProfile/
│   │   │       │   │   ├── HealthObservationControllerTest.php
│   │   │       │   │   ├── HealthObservationTrendControllerTest.php
│   │   │       │   │   ├── NutritionProfileControllerTest.php
│   │   │       │   │   ├── ProfileMetricsControllerTest.php
│   │   │       │   │   ├── UserFoodPreferenceControllerTest.php
│   │   │       │   │   ├── UserHealthConditionControllerTest.php
│   │   │       │   │   └── UserHealthConditionStatusControllerTest.php
│   │   │       │   ├── MedicalContent/
│   │   │       │   │   └── ApplicableGuidanceControllerTest.php
│   │   │       │   ├── NutritionLibrary/
│   │   │       │   │   ├── ImageDiscoveryControllerTest.php
│   │   │       │   │   ├── LibraryAllergenControllerTest.php
│   │   │       │   │   ├── LibraryDishControllerTest.php
│   │   │       │   │   ├── LibraryFoodGroupControllerTest.php
│   │   │       │   │   ├── LibraryFoodItemControllerTest.php
│   │   │       │   │   ├── LibraryFoodItemNutritionControllerTest.php
│   │   │       │   │   ├── LibraryHealthConditionControllerTest.php
│   │   │       │   │   ├── LibraryHealthIndicatorControllerTest.php
│   │   │       │   │   ├── LibraryNutrientControllerTest.php
│   │   │       │   │   ├── LibraryRecipeControllerTest.php
│   │   │       │   │   ├── LibraryRecipeScaleControllerTest.php
│   │   │       │   │   ├── LibraryReleaseMetadataControllerTest.php
│   │   │       │   │   ├── LibraryUnitControllerTest.php
│   │   │       │   │   ├── RecommendationControllerTest.php
│   │   │       │   │   ├── ReferenceBundleControllerTest.php
│   │   │       │   │   ├── ReferenceDeltaControllerTest.php
│   │   │       │   │   └── ReferenceManifestControllerTest.php
│   │   │       │   ├── PlanAdherence/
│   │   │       │   │   ├── ActualIntakeControllerTest.php
│   │   │       │   │   ├── ConsumptionHistoryControllerTest.php
│   │   │       │   │   ├── DailyAdherenceControllerTest.php
│   │   │       │   │   ├── ItemConsumptionControllerTest.php
│   │   │       │   │   ├── ItemConsumptionCorrectionControllerTest.php
│   │   │       │   │   ├── ItemNoteControllerTest.php
│   │   │       │   │   ├── MealNoteControllerTest.php
│   │   │       │   │   ├── MealStatusControllerTest.php
│   │   │       │   │   ├── MeasurementProgressControllerTest.php
│   │   │       │   │   ├── PeriodicSummaryControllerTest.php
│   │   │       │   │   ├── PlanFeedbackControllerTest.php
│   │   │       │   │   ├── PlannedVsActualControllerTest.php
│   │   │       │   │   ├── ReevaluationSuggestionControllerTest.php
│   │   │       │   │   ├── RepeatedDeviationsControllerTest.php
│   │   │       │   │   ├── TodayMealsControllerTest.php
│   │   │       │   │   ├── UnplannedIntakeControllerTest.php
│   │   │       │   │   ├── UsabilityFeedbackControllerTest.php
│   │   │       │   │   └── WeeklyAdherenceControllerTest.php
│   │   │       │   └── Synchronization/
│   │   │       │       ├── SyncConflictControllerTest.php
│   │   │       │       ├── SyncOperationControllerTest.php
│   │   │       │       └── SyncPushControllerTest.php
│   │   │       ├── Public/
│   │   │       │   ├── IdentityAccess/
│   │   │       │   │   ├── LoginControllerTest.php
│   │   │       │   │   ├── PasswordResetControllerTest.php
│   │   │       │   │   ├── PasswordResetRequestControllerTest.php
│   │   │       │   │   ├── RegisterMemberControllerTest.php
│   │   │       │   │   ├── ResendContactVerificationControllerTest.php
│   │   │       │   │   └── VerifyContactControllerTest.php
│   │   │       │   └── System/
│   │   │       │       └── VersionControllerTest.php   # MOB-10
│   │   │       └── Staff/
│   │   │           ├── Administration/
│   │   │           │   ├── AdminDashboardControllerTest.php
│   │   │           │   ├── BackupControllerTest.php
│   │   │           │   ├── CalculationEvaluationControllerTest.php
│   │   │           │   ├── CriteriaEvaluationControllerTest.php
│   │   │           │   ├── DataQualityIndicatorsControllerTest.php
│   │   │           │   ├── EvaluationReportControllerTest.php
│   │   │           │   ├── PlanQualityReviewControllerTest.php
│   │   │           │   ├── ReferenceDataExportControllerTest.php
│   │   │           │   ├── SystemSettingControllerTest.php
│   │   │           │   └── UsabilityFeedbackListControllerTest.php
│   │   │           ├── ContentGovernance/
│   │   │           │   ├── AuditEventControllerTest.php
│   │   │           │   ├── AuditEventExportControllerTest.php
│   │   │           │   ├── DataReleaseArchiveControllerTest.php
│   │   │           │   ├── DataReleaseComparisonControllerTest.php
│   │   │           │   ├── DataReleaseControllerTest.php
│   │   │           │   ├── DataReleaseCorrectionControllerTest.php
│   │   │           │   ├── DataReleaseImportControllerTest.php
│   │   │           │   ├── DataReleaseInspectionControllerTest.php
│   │   │           │   ├── DataReleasePublicationControllerTest.php
│   │   │           │   ├── DataReleaseReviewControllerTest.php
│   │   │           │   ├── DataReleaseSubmissionControllerTest.php
│   │   │           │   ├── DataReleaseValidationControllerTest.php
│   │   │           │   ├── DataSourceControllerTest.php
│   │   │           │   └── OperationalReleaseControllerTest.php
│   │   │           ├── FoodCatalog/
│   │   │           │   ├── AllergenControllerTest.php
│   │   │           │   ├── AllergenDeactivationControllerTest.php
│   │   │           │   ├── DishControllerTest.php
│   │   │           │   ├── DishDeactivationControllerTest.php
│   │   │           │   ├── FoodAllergenControllerTest.php
│   │   │           │   ├── FoodGroupControllerTest.php
│   │   │           │   ├── FoodGroupDeactivationControllerTest.php
│   │   │           │   ├── FoodGroupParentControllerTest.php
│   │   │           │   ├── FoodItemCompletenessControllerTest.php
│   │   │           │   ├── FoodItemControllerTest.php
│   │   │           │   ├── FoodItemDeactivationControllerTest.php
│   │   │           │   ├── FoodItemDuplicatesControllerTest.php
│   │   │           │   ├── FoodNutrientValueControllerTest.php
│   │   │           │   ├── FoodPortionControllerTest.php
│   │   │           │   ├── FoodPortionDefaultControllerTest.php
│   │   │           │   ├── MeasurementUnitControllerTest.php
│   │   │           │   ├── MeasurementUnitDeactivationControllerTest.php
│   │   │           │   ├── NutrientControllerTest.php
│   │   │           │   ├── NutrientDeactivationControllerTest.php
│   │   │           │   ├── RecipeAllergensControllerTest.php
│   │   │           │   ├── RecipeCompletenessControllerTest.php
│   │   │           │   ├── RecipeControllerTest.php
│   │   │           │   ├── RecipeDeactivationControllerTest.php
│   │   │           │   ├── RecipeIngredientControllerTest.php
│   │   │           │   ├── RecipeIngredientOrderControllerTest.php
│   │   │           │   ├── RecipeNutritionControllerTest.php
│   │   │           │   ├── RecipeReviewControllerTest.php
│   │   │           │   ├── RecipeSubmissionControllerTest.php
│   │   │           │   └── RecipeVersionControllerTest.php
│   │   │           ├── IdentityAccess/
│   │   │           │   ├── TeamAccountClosureControllerTest.php
│   │   │           │   ├── TeamAccountControllerTest.php
│   │   │           │   ├── TeamAccountRoleControllerTest.php
│   │   │           │   └── TeamAccountSuspensionControllerTest.php
│   │   │           └── MedicalContent/
│   │   │               ├── DiseaseStageControllerTest.php
│   │   │               ├── HealthConditionControllerTest.php
│   │   │               ├── HealthConditionDeactivationControllerTest.php
│   │   │               ├── HealthIndicatorControllerTest.php
│   │   │               ├── HealthIndicatorDeactivationControllerTest.php
│   │   │               ├── IndicatorCriterionControllerTest.php
│   │   │               ├── IndicatorCriterionReviewControllerTest.php
│   │   │               ├── IndicatorCriterionSimulationControllerTest.php
│   │   │               ├── IndicatorCriterionSubmissionControllerTest.php
│   │   │               ├── IndicatorCriterionValidationControllerTest.php
│   │   │               ├── NutrientCriterionControllerTest.php
│   │   │               ├── NutrientCriterionReviewControllerTest.php
│   │   │               ├── NutrientCriterionSimulationControllerTest.php
│   │   │               ├── NutrientCriterionSubmissionControllerTest.php
│   │   │               └── NutrientCriterionValidationControllerTest.php
│   │   ├── Authorization/
│   │   │   ├── NoNutritionistRoleTest.php   # AUTH-12
│   │   │   ├── OwnershipIsolationTest.php   # NFR-SEC-03: member A cannot touch member B
│   │   │   ├── RolePermissionMatrixTest.php   # AUTH-08: every route × every role
│   │   │   ├── SeparationOfDutiesTest.php   # AUTH-09
│   │   │   ├── SuspendedAccountTest.php   # AUTH-07,10
│   │   │   └── UnauthenticatedAccessTest.php   # AUTH-03
│   │   ├── Http/
│   │   │   ├── Middleware/
│   │   │   │   ├── AddApiVersionHeadersTest.php
│   │   │   │   ├── AssignRequestIdTest.php
│   │   │   │   ├── EnsureAccountIsActiveTest.php
│   │   │   │   ├── EnsureClientVersionCompatibleTest.php
│   │   │   │   ├── EnsureRoleTest.php
│   │   │   │   ├── ForbidPublishedMutationTest.php
│   │   │   │   ├── ForceJsonResponseTest.php
│   │   │   │   ├── RequireIdempotencyKeyTest.php
│   │   │   │   └── SetRequestLocaleTest.php
│   │   │   ├── ApiVersionHeadersTest.php   # NFR-MNT-02
│   │   │   ├── ErrorEnvelopeTest.php   # NFR-USE-03
│   │   │   ├── LocaleAndRtlPayloadTest.php   # NFR-USE-01
│   │   │   ├── PaginationTest.php   # NFR-PER-02
│   │   │   ├── RateLimitTest.php
│   │   │   └── RouteInventoryTest.php   # every route has controller, request, test, policy check
│   │   └── Workflows/
│   │       ├── CriterionReviewWorkflowTest.php   # STD-02..10
│   │       ├── GenerateAndTrackWorkflowTest.php   # GEN, PLN, TRK, PRG
│   │       ├── MemberOnboardingWorkflowTest.php   # AUTH-01..04
│   │       ├── OfflineSyncWorkflowTest.php   # MOB-02,03,06,07
│   │       ├── RecipeApprovalWorkflowTest.php   # REC-02..10
│   │       └── ReleaseLifecycleWorkflowTest.php   # REL-03..10
│   ├── Fixtures/
│   │   ├── golden/
│   │   │   ├── adherence_cases.json   # PRG-01,03
│   │   │   ├── arabic_normalization_cases.json   # FOOD-10
│   │   │   ├── calculation_cases.json   # EVL-01; shared with Flutter (MOB-13)
│   │   │   ├── criteria_cases.json   # EVL-02; STD-12 all/any, unknown, conflicts
│   │   │   ├── generation_scenarios.json   # GEN-04,15; EVL-03
│   │   │   ├── rounding_cases.json   # CAL-10
│   │   │   └── unit_conversion_cases.json   # CAL-01
│   │   └── imports/
│   │       ├── duplicates.csv   # REL-04,05
│   │       ├── invalid_units.csv   # REL-04,05
│   │       ├── missing_required_fields.csv   # REL-04,05
│   │       ├── valid_release.csv   # REL-04,05
│   │       └── valid_release.json   # REL-04,05
│   ├── Integration/
│   │   ├── Actions/
│   │   │   ├── Administration/
│   │   │   │   ├── Backups/
│   │   │   │   │   ├── ListBackupsActionTest.php
│   │   │   │   │   ├── RequestBackupActionTest.php
│   │   │   │   │   ├── RestoreBackupActionTest.php
│   │   │   │   │   └── RunBackupActionTest.php
│   │   │   │   ├── Dashboard/
│   │   │   │   │   ├── ComputeDataQualityIndicatorsActionTest.php
│   │   │   │   │   ├── ShowAdminDashboardActionTest.php
│   │   │   │   │   └── ShowDataQualityIndicatorsActionTest.php
│   │   │   │   ├── Evaluation/
│   │   │   │   │   ├── IssueEvaluationReportActionTest.php
│   │   │   │   │   ├── ListPlansForQualityReviewActionTest.php
│   │   │   │   │   ├── ListUsabilityFeedbackActionTest.php
│   │   │   │   │   ├── RecordPlanQualityReviewActionTest.php
│   │   │   │   │   ├── RunCalculationEvaluationActionTest.php
│   │   │   │   │   └── RunCriteriaEvaluationActionTest.php
│   │   │   │   ├── Export/
│   │   │   │   │   └── ExportReferenceDataActionTest.php
│   │   │   │   └── Settings/
│   │   │   │       ├── ListSystemSettingsActionTest.php
│   │   │   │       └── UpdateSystemSettingActionTest.php
│   │   │   ├── ContentGovernance/
│   │   │   │   ├── Audit/
│   │   │   │   │   ├── ExportAuditEventsActionTest.php
│   │   │   │   │   ├── ListAuditEventsActionTest.php
│   │   │   │   │   ├── RecordAuditEventActionTest.php
│   │   │   │   │   └── ShowAuditEventActionTest.php
│   │   │   │   ├── Releases/
│   │   │   │   │   ├── ArchiveReleaseActionTest.php
│   │   │   │   │   ├── CompareReleasesActionTest.php
│   │   │   │   │   ├── CreateCorrectionReleaseActionTest.php
│   │   │   │   │   ├── CreateDataReleaseActionTest.php
│   │   │   │   │   ├── ImportReleaseBatchActionTest.php
│   │   │   │   │   ├── InspectReleaseActionTest.php
│   │   │   │   │   ├── ListDataReleasesActionTest.php
│   │   │   │   │   ├── PublishReleaseActionTest.php
│   │   │   │   │   ├── RecordReleaseReviewDecisionActionTest.php
│   │   │   │   │   ├── SelectOperationalReleaseActionTest.php
│   │   │   │   │   ├── ShowDataReleaseActionTest.php
│   │   │   │   │   ├── ShowReleaseImportActionTest.php
│   │   │   │   │   ├── SubmitReleaseForReviewActionTest.php
│   │   │   │   │   ├── UpdateDataReleaseActionTest.php
│   │   │   │   │   └── ValidateReleaseActionTest.php
│   │   │   │   └── Sources/
│   │   │   │       ├── CreateDataSourceActionTest.php
│   │   │   │       ├── DeleteDataSourceActionTest.php
│   │   │   │       ├── ListDataSourcesActionTest.php
│   │   │   │       ├── ShowDataSourceActionTest.php
│   │   │   │       └── UpdateDataSourceActionTest.php
│   │   │   ├── DietPlan/
│   │   │   │   ├── Generation/
│   │   │   │   │   ├── EvaluatePlanComplianceActionTest.php
│   │   │   │   │   ├── GeneratePlanActionTest.php
│   │   │   │   │   ├── ReportGenerationInfeasibilityActionTest.php
│   │   │   │   │   └── ShowGenerationReportActionTest.php
│   │   │   │   ├── MealItems/
│   │   │   │   │   ├── CreatePlanMealItemActionTest.php
│   │   │   │   │   ├── DeletePlanMealItemActionTest.php
│   │   │   │   │   ├── ListPlanMealItemsActionTest.php
│   │   │   │   │   ├── ShowPlanMealItemActionTest.php
│   │   │   │   │   ├── SubstitutePlanMealItemActionTest.php
│   │   │   │   │   └── UpdatePlanMealItemActionTest.php
│   │   │   │   ├── Meals/
│   │   │   │   │   ├── CreatePlanMealActionTest.php
│   │   │   │   │   ├── DeletePlanMealActionTest.php
│   │   │   │   │   ├── ListPlanMealsActionTest.php
│   │   │   │   │   ├── ReorderPlanMealsActionTest.php
│   │   │   │   │   ├── ShowPlanMealActionTest.php
│   │   │   │   │   └── UpdatePlanMealActionTest.php
│   │   │   │   ├── Plans/
│   │   │   │   │   ├── ActivatePlanActionTest.php
│   │   │   │   │   ├── ArchivePlanActionTest.php
│   │   │   │   │   ├── CompletePlanActionTest.php
│   │   │   │   │   ├── CreateManualPlanActionTest.php
│   │   │   │   │   ├── DeleteDraftPlanActionTest.php
│   │   │   │   │   ├── DuplicatePlanActionTest.php
│   │   │   │   │   ├── ListNutritionPlansActionTest.php
│   │   │   │   │   ├── MarkPlanStaleActionTest.php
│   │   │   │   │   ├── PausePlanActionTest.php
│   │   │   │   │   ├── RecalculatePlanActionTest.php
│   │   │   │   │   ├── ResumePlanActionTest.php
│   │   │   │   │   ├── ShowNutritionPlanActionTest.php
│   │   │   │   │   ├── ShowPlanStalenessActionTest.php
│   │   │   │   │   └── UpdateNutritionPlanActionTest.php
│   │   │   │   └── Views/
│   │   │   │       ├── ExportPlanPdfActionTest.php
│   │   │   │       ├── ShowPlanDayViewActionTest.php
│   │   │   │       └── ShowPlanWeekViewActionTest.php
│   │   │   ├── FoodCatalog/
│   │   │   │   ├── Allergens/
│   │   │   │   │   ├── CreateAllergenActionTest.php
│   │   │   │   │   ├── DeactivateAllergenActionTest.php
│   │   │   │   │   ├── ListAllergensActionTest.php
│   │   │   │   │   ├── ReactivateAllergenActionTest.php
│   │   │   │   │   ├── ShowAllergenActionTest.php
│   │   │   │   │   └── UpdateAllergenActionTest.php
│   │   │   │   ├── Dishes/
│   │   │   │   │   ├── CreateDishActionTest.php
│   │   │   │   │   ├── DeactivateDishActionTest.php
│   │   │   │   │   ├── ListDishesActionTest.php
│   │   │   │   │   ├── ReactivateDishActionTest.php
│   │   │   │   │   ├── ShowDishActionTest.php
│   │   │   │   │   └── UpdateDishActionTest.php
│   │   │   │   ├── FoodAllergens/
│   │   │   │   │   ├── CreateFoodAllergenActionTest.php
│   │   │   │   │   ├── DeleteFoodAllergenActionTest.php
│   │   │   │   │   ├── ListFoodAllergensActionTest.php
│   │   │   │   │   ├── ShowFoodAllergenActionTest.php
│   │   │   │   │   └── UpdateFoodAllergenActionTest.php
│   │   │   │   ├── FoodGroups/
│   │   │   │   │   ├── CreateFoodGroupActionTest.php
│   │   │   │   │   ├── DeactivateFoodGroupActionTest.php
│   │   │   │   │   ├── ListFoodGroupsActionTest.php
│   │   │   │   │   ├── MoveFoodGroupActionTest.php
│   │   │   │   │   ├── ReactivateFoodGroupActionTest.php
│   │   │   │   │   ├── ShowFoodGroupActionTest.php
│   │   │   │   │   └── UpdateFoodGroupActionTest.php
│   │   │   │   ├── FoodItems/
│   │   │   │   │   ├── CalculateFoodItemNutritionActionTest.php
│   │   │   │   │   ├── CreateFoodItemActionTest.php
│   │   │   │   │   ├── DeactivateFoodItemActionTest.php
│   │   │   │   │   ├── DetectDuplicateFoodItemsActionTest.php
│   │   │   │   │   ├── ListFoodItemCompletenessIssuesActionTest.php
│   │   │   │   │   ├── ListFoodItemsActionTest.php
│   │   │   │   │   ├── ReactivateFoodItemActionTest.php
│   │   │   │   │   ├── ShowFoodItemActionTest.php
│   │   │   │   │   └── UpdateFoodItemActionTest.php
│   │   │   │   ├── Ingredients/
│   │   │   │   │   ├── CreateRecipeIngredientActionTest.php
│   │   │   │   │   ├── DeleteRecipeIngredientActionTest.php
│   │   │   │   │   ├── ListRecipeIngredientsActionTest.php
│   │   │   │   │   ├── ReorderRecipeIngredientsActionTest.php
│   │   │   │   │   ├── ShowRecipeIngredientActionTest.php
│   │   │   │   │   └── UpdateRecipeIngredientActionTest.php
│   │   │   │   ├── NutrientValues/
│   │   │   │   │   ├── CreateFoodNutrientValueActionTest.php
│   │   │   │   │   ├── DeleteFoodNutrientValueActionTest.php
│   │   │   │   │   ├── ListFoodNutrientValuesActionTest.php
│   │   │   │   │   ├── ShowFoodNutrientValueActionTest.php
│   │   │   │   │   └── UpdateFoodNutrientValueActionTest.php
│   │   │   │   ├── Nutrients/
│   │   │   │   │   ├── CreateNutrientActionTest.php
│   │   │   │   │   ├── DeactivateNutrientActionTest.php
│   │   │   │   │   ├── ListNutrientsActionTest.php
│   │   │   │   │   ├── ReactivateNutrientActionTest.php
│   │   │   │   │   ├── ShowNutrientActionTest.php
│   │   │   │   │   └── UpdateNutrientActionTest.php
│   │   │   │   ├── Portions/
│   │   │   │   │   ├── CreateFoodPortionActionTest.php
│   │   │   │   │   ├── DeleteFoodPortionActionTest.php
│   │   │   │   │   ├── ListFoodPortionsActionTest.php
│   │   │   │   │   ├── SetDefaultFoodPortionActionTest.php
│   │   │   │   │   ├── ShowFoodPortionActionTest.php
│   │   │   │   │   └── UpdateFoodPortionActionTest.php
│   │   │   │   ├── Recipes/
│   │   │   │   │   ├── CalculateRecipeNutritionActionTest.php
│   │   │   │   │   ├── CreateRecipeActionTest.php
│   │   │   │   │   ├── CreateRecipeVersionActionTest.php
│   │   │   │   │   ├── DeactivateRecipeActionTest.php
│   │   │   │   │   ├── ListRecipesActionTest.php
│   │   │   │   │   ├── ReactivateRecipeActionTest.php
│   │   │   │   │   ├── ResolveRecipeAllergensActionTest.php
│   │   │   │   │   ├── ReviewRecipeActionTest.php
│   │   │   │   │   ├── ShowRecipeActionTest.php
│   │   │   │   │   ├── SubmitRecipeForReviewActionTest.php
│   │   │   │   │   ├── UpdateRecipeActionTest.php
│   │   │   │   │   └── ValidateRecipeCompletenessActionTest.php
│   │   │   │   └── Units/
│   │   │   │       ├── CreateMeasurementUnitActionTest.php
│   │   │   │       ├── DeactivateMeasurementUnitActionTest.php
│   │   │   │       ├── ListMeasurementUnitsActionTest.php
│   │   │   │       ├── ReactivateMeasurementUnitActionTest.php
│   │   │   │       ├── ShowMeasurementUnitActionTest.php
│   │   │   │       └── UpdateMeasurementUnitActionTest.php
│   │   │   ├── HealthProfile/
│   │   │   │   ├── Conditions/
│   │   │   │   │   ├── AddUserHealthConditionActionTest.php
│   │   │   │   │   ├── ChangeUserHealthConditionStatusActionTest.php
│   │   │   │   │   ├── ListUserHealthConditionsActionTest.php
│   │   │   │   │   ├── ShowUserHealthConditionActionTest.php
│   │   │   │   │   └── UpdateUserHealthConditionActionTest.php
│   │   │   │   ├── Observations/
│   │   │   │   │   ├── ListHealthObservationsActionTest.php
│   │   │   │   │   ├── RecordHealthObservationActionTest.php
│   │   │   │   │   ├── ShowHealthObservationActionTest.php
│   │   │   │   │   └── ShowHealthObservationTrendActionTest.php
│   │   │   │   ├── Preferences/
│   │   │   │   │   ├── ListUserFoodPreferencesActionTest.php
│   │   │   │   │   ├── RemoveUserFoodPreferenceActionTest.php
│   │   │   │   │   └── SetUserFoodPreferenceActionTest.php
│   │   │   │   └── Profile/
│   │   │   │       ├── DetectProfileChangeImpactActionTest.php
│   │   │   │       ├── SaveNutritionProfileActionTest.php
│   │   │   │       ├── ShowNutritionProfileActionTest.php
│   │   │   │       └── ShowProfileMetricsActionTest.php
│   │   │   ├── IdentityAccess/
│   │   │   │   ├── Account/
│   │   │   │   │   ├── CloseAccountActionTest.php
│   │   │   │   │   ├── ExportOwnDataActionTest.php
│   │   │   │   │   ├── RequestAccountClosureActionTest.php
│   │   │   │   │   ├── ShowOwnAccountActionTest.php
│   │   │   │   │   └── UpdateOwnAccountActionTest.php
│   │   │   │   ├── Auth/
│   │   │   │   │   ├── ChangePasswordActionTest.php
│   │   │   │   │   ├── LoginActionTest.php
│   │   │   │   │   ├── LogoutActionTest.php
│   │   │   │   │   ├── RegisterMemberActionTest.php
│   │   │   │   │   ├── RequestPasswordResetActionTest.php
│   │   │   │   │   ├── ResendContactVerificationActionTest.php
│   │   │   │   │   ├── ResetPasswordActionTest.php
│   │   │   │   │   ├── RotateAccessTokenActionTest.php
│   │   │   │   │   └── VerifyContactActionTest.php
│   │   │   │   └── Team/
│   │   │   │       ├── AssignTeamAccountRoleActionTest.php
│   │   │   │       ├── CloseTeamAccountActionTest.php
│   │   │   │       ├── CreateTeamAccountActionTest.php
│   │   │   │       ├── ListTeamAccountsActionTest.php
│   │   │   │       ├── ReactivateTeamAccountActionTest.php
│   │   │   │       ├── ShowTeamAccountActionTest.php
│   │   │   │       └── SuspendTeamAccountActionTest.php
│   │   │   ├── MedicalContent/
│   │   │   │   ├── Conditions/
│   │   │   │   │   ├── CreateHealthConditionActionTest.php
│   │   │   │   │   ├── DeactivateHealthConditionActionTest.php
│   │   │   │   │   ├── ListHealthConditionsActionTest.php
│   │   │   │   │   ├── ReactivateHealthConditionActionTest.php
│   │   │   │   │   ├── ShowHealthConditionActionTest.php
│   │   │   │   │   └── UpdateHealthConditionActionTest.php
│   │   │   │   ├── Criteria/
│   │   │   │   │   ├── CreateIndicatorCriterionActionTest.php
│   │   │   │   │   ├── CreateNutrientCriterionActionTest.php
│   │   │   │   │   ├── DeleteIndicatorCriterionActionTest.php
│   │   │   │   │   ├── DeleteNutrientCriterionActionTest.php
│   │   │   │   │   ├── ListIndicatorCriteriaActionTest.php
│   │   │   │   │   ├── ListNutrientCriteriaActionTest.php
│   │   │   │   │   ├── ReviewIndicatorCriterionActionTest.php
│   │   │   │   │   ├── ReviewNutrientCriterionActionTest.php
│   │   │   │   │   ├── ShowIndicatorCriterionActionTest.php
│   │   │   │   │   ├── ShowNutrientCriterionActionTest.php
│   │   │   │   │   ├── SimulateIndicatorCriterionActionTest.php
│   │   │   │   │   ├── SimulateNutrientCriterionActionTest.php
│   │   │   │   │   ├── SubmitIndicatorCriterionForReviewActionTest.php
│   │   │   │   │   ├── SubmitNutrientCriterionForReviewActionTest.php
│   │   │   │   │   ├── UpdateIndicatorCriterionActionTest.php
│   │   │   │   │   ├── UpdateNutrientCriterionActionTest.php
│   │   │   │   │   ├── ValidateIndicatorCriterionActionTest.php
│   │   │   │   │   └── ValidateNutrientCriterionActionTest.php
│   │   │   │   ├── Guidance/
│   │   │   │   │   └── ListApplicableGuidanceActionTest.php
│   │   │   │   ├── Indicators/
│   │   │   │   │   ├── CreateHealthIndicatorActionTest.php
│   │   │   │   │   ├── DeactivateHealthIndicatorActionTest.php
│   │   │   │   │   ├── ListHealthIndicatorsActionTest.php
│   │   │   │   │   ├── ReactivateHealthIndicatorActionTest.php
│   │   │   │   │   ├── ShowHealthIndicatorActionTest.php
│   │   │   │   │   └── UpdateHealthIndicatorActionTest.php
│   │   │   │   └── Stages/
│   │   │   │       ├── CreateDiseaseStageActionTest.php
│   │   │   │       ├── ListDiseaseStagesActionTest.php
│   │   │   │       ├── ShowDiseaseStageActionTest.php
│   │   │   │       └── UpdateDiseaseStageActionTest.php
│   │   │   ├── NutritionLibrary/
│   │   │   │   ├── Discovery/
│   │   │   │   │   ├── DiscoverProductByImageActionTest.php
│   │   │   │   │   └── ListPersonalizedRecommendationsActionTest.php
│   │   │   │   ├── Foods/
│   │   │   │   │   ├── CalculateFoodPortionNutritionActionTest.php
│   │   │   │   │   ├── SearchFoodItemsActionTest.php
│   │   │   │   │   └── ShowPublishedFoodItemActionTest.php
│   │   │   │   ├── Recipes/
│   │   │   │   │   ├── ListPublishedDishesActionTest.php
│   │   │   │   │   ├── ScalePublishedRecipeActionTest.php
│   │   │   │   │   ├── SearchRecipesActionTest.php
│   │   │   │   │   └── ShowPublishedRecipeActionTest.php
│   │   │   │   ├── Reference/
│   │   │   │   │   ├── ListPublishedAllergensActionTest.php
│   │   │   │   │   ├── ListPublishedFoodGroupsActionTest.php
│   │   │   │   │   ├── ListPublishedHealthConditionsActionTest.php
│   │   │   │   │   ├── ListPublishedHealthIndicatorsActionTest.php
│   │   │   │   │   ├── ListPublishedNutrientsActionTest.php
│   │   │   │   │   └── ListPublishedUnitsActionTest.php
│   │   │   │   ├── Release/
│   │   │   │   │   └── ShowActiveReleaseMetadataActionTest.php
│   │   │   │   └── Sync/
│   │   │   │       ├── DownloadReferenceBundleActionTest.php
│   │   │   │       ├── DownloadReferenceDeltaActionTest.php
│   │   │   │       └── ShowReferenceManifestActionTest.php
│   │   │   ├── PlanAdherence/
│   │   │   │   ├── Feedback/
│   │   │   │   │   ├── ListPlanFeedbackActionTest.php
│   │   │   │   │   ├── SubmitPlanFeedbackActionTest.php
│   │   │   │   │   └── SubmitUsabilityFeedbackActionTest.php
│   │   │   │   ├── Progress/
│   │   │   │   │   ├── ComparePlannedVsActualActionTest.php
│   │   │   │   │   ├── ListRepeatedDeviationsActionTest.php
│   │   │   │   │   ├── ShowDailyAdherenceActionTest.php
│   │   │   │   │   ├── ShowMeasurementProgressActionTest.php
│   │   │   │   │   ├── ShowPeriodicSummaryActionTest.php
│   │   │   │   │   ├── ShowWeeklyAdherenceActionTest.php
│   │   │   │   │   └── SuggestPlanReevaluationActionTest.php
│   │   │   │   ├── Tracking/
│   │   │   │   │   ├── CalculateActualIntakeActionTest.php
│   │   │   │   │   ├── CorrectConsumptionRecordActionTest.php
│   │   │   │   │   ├── ListConsumptionHistoryActionTest.php
│   │   │   │   │   ├── MarkMealStatusActionTest.php
│   │   │   │   │   ├── RecordItemConsumptionActionTest.php
│   │   │   │   │   ├── RecordItemNoteActionTest.php
│   │   │   │   │   ├── RecordMealNoteActionTest.php
│   │   │   │   │   └── ShowTodayMealsActionTest.php
│   │   │   │   └── Unplanned/
│   │   │   │       ├── CreateUnplannedIntakeActionTest.php
│   │   │   │       ├── DeleteUnplannedIntakeActionTest.php
│   │   │   │       ├── ListUnplannedIntakesActionTest.php
│   │   │   │       ├── ShowUnplannedIntakeActionTest.php
│   │   │   │       └── UpdateUnplannedIntakeActionTest.php
│   │   │   └── Synchronization/
│   │   │       ├── Conflicts/
│   │   │       │   ├── ListSyncConflictsActionTest.php
│   │   │       │   └── ResolveSyncConflictActionTest.php
│   │   │       └── Operations/
│   │   │           ├── ListSyncOperationsActionTest.php
│   │   │           ├── ProcessClientOperationActionTest.php
│   │   │           ├── PushClientOperationsActionTest.php
│   │   │           └── ShowSyncOperationActionTest.php
│   │   ├── Commands/
│   │   │   ├── DetectStalePlansCommandTest.php
│   │   │   ├── EvaluateCalculationsCommandTest.php
│   │   │   ├── EvaluateCriteriaCommandTest.php
│   │   │   ├── ExportCalculationVectorsCommandTest.php
│   │   │   ├── IssueEvaluationReportCommandTest.php
│   │   │   ├── PruneSyncOperationsCommandTest.php
│   │   │   ├── PurgeExpiredContactVerificationsCommandTest.php
│   │   │   ├── RestoreBackupCommandTest.php
│   │   │   ├── RunBackupCommandTest.php
│   │   │   └── VerifyAuditIntegrityCommandTest.php
│   │   ├── Jobs/
│   │   │   ├── Administration/
│   │   │   │   ├── ExportReferenceDataJobTest.php
│   │   │   │   └── RunBackupJobTest.php
│   │   │   ├── ContentGovernance/
│   │   │   │   ├── ExportAuditEventsJobTest.php
│   │   │   │   ├── ImportReleaseBatchJobTest.php
│   │   │   │   ├── PublishReleaseJobTest.php
│   │   │   │   └── ValidateReleaseJobTest.php
│   │   │   ├── DietPlan/
│   │   │   │   ├── GeneratePlanJobTest.php
│   │   │   │   └── GeneratePlanPdfJobTest.php
│   │   │   ├── IdentityAccess/
│   │   │   │   └── ProcessAccountClosureJobTest.php
│   │   │   ├── NutritionLibrary/
│   │   │   │   └── BuildReferenceBundleJobTest.php
│   │   │   └── Synchronization/
│   │   │       └── ProcessClientOperationJobTest.php
│   │   ├── Listeners/
│   │   │   ├── ContentGovernance/
│   │   │   │   └── RecordReleaseAuditListenerTest.php
│   │   │   ├── DietPlan/
│   │   │   │   └── MarkPlansStaleListenerTest.php
│   │   │   ├── IdentityAccess/
│   │   │   │   ├── RevokeAccessTokensListenerTest.php
│   │   │   │   └── SendContactVerificationListenerTest.php
│   │   │   └── NutritionLibrary/
│   │   │       ├── InvalidateLibraryCacheListenerTest.php
│   │   │       └── RebuildReferenceBundleListenerTest.php
│   │   └── Models/
│   │       ├── Administration/
│   │       │   ├── BackupRunTest.php
│   │       │   ├── PlanQualityReviewTest.php
│   │       │   └── SystemSettingTest.php
│   │       ├── ContentGovernance/
│   │       │   ├── DataAuditEventTest.php
│   │       │   ├── DataReleaseImportTest.php
│   │       │   ├── DataReleaseTest.php
│   │       │   ├── DataReleaseValidationIssueTest.php
│   │       │   └── DataSourceTest.php
│   │       ├── DietPlan/
│   │       │   ├── NutritionPlanTest.php
│   │       │   ├── PlanAppliedCriterionTest.php
│   │       │   ├── PlanMealItemTest.php
│   │       │   ├── PlanMealTest.php
│   │       │   └── PlanSnapshotTest.php
│   │       ├── FoodCatalog/
│   │       │   ├── AllergenTest.php
│   │       │   ├── DishTest.php
│   │       │   ├── FoodAllergenTest.php
│   │       │   ├── FoodGroupTest.php
│   │       │   ├── FoodItemTest.php
│   │       │   ├── FoodNutrientValueTest.php
│   │       │   ├── FoodPortionTest.php
│   │       │   ├── MeasurementUnitTest.php
│   │       │   ├── NutrientTest.php
│   │       │   ├── RecipeIngredientTest.php
│   │       │   └── RecipeTest.php
│   │       ├── HealthProfile/
│   │       │   ├── HealthObservationTest.php
│   │       │   ├── NutritionProfileTest.php
│   │       │   ├── UserFoodPreferenceTest.php
│   │       │   └── UserHealthConditionTest.php
│   │       ├── IdentityAccess/
│   │       │   ├── ContactVerificationTest.php
│   │       │   └── UserTest.php
│   │       ├── MedicalContent/
│   │       │   ├── DiseaseStageTest.php
│   │       │   ├── HealthConditionTest.php
│   │       │   ├── HealthIndicatorTest.php
│   │       │   ├── IndicatorCriterionTest.php
│   │       │   └── NutrientCriterionTest.php
│   │       ├── PlanAdherence/
│   │       │   ├── ConsumptionRevisionTest.php
│   │       │   ├── PlanFeedbackTest.php
│   │       │   ├── UnplannedIntakeTest.php
│   │       │   └── UsabilityFeedbackTest.php
│   │       └── Synchronization/
│   │           └── SyncOperationTest.php
│   ├── Performance/
│   │   ├── k6-library-search.js   # NFR-PER-01
│   │   ├── k6-plan-generation.js   # NFR-PER-01
│   │   ├── k6-sync-push.js   # NFR-PER-01
│   │   └── thresholds.json   # NFR-PER-01
│   ├── Security/
│   │   ├── HealthDataExposureTest.php   # NFR-SEC-04
│   │   ├── MassAssignmentTest.php
│   │   ├── PasswordHashingTest.php   # NFR-SEC-02
│   │   ├── SensitiveDataLoggingTest.php   # NFR-MNT-05
│   │   └── TokenRevocationTest.php   # AUTH-10; NFR-SEC-05
│   ├── Support/
│   │   ├── ActsAsRole.php
│   │   ├── AssertsApiError.php
│   │   ├── BuildsPlanFixtures.php
│   │   ├── BuildsReleaseFixtures.php
│   │   ├── FakesClock.php
│   │   └── LoadsGoldenCases.php
│   ├── Unit/
│   │   ├── Enums/
│   │   │   ├── AccountRoleTest.php   # AUTH-12 no nutritionist role
│   │   │   └── EnumSchemaParityTest.php   # every CHECK-IN list in schema == enum cases
│   │   ├── Exceptions/
│   │   │   └── ApiExceptionRendererTest.php   # NFR-USE-03
│   │   ├── Rules/
│   │   │   ├── ArabicNameRequiredRuleTest.php
│   │   │   ├── ClientUuidRuleTest.php
│   │   │   ├── CriterionRangeConsistencyRuleTest.php
│   │   │   ├── NoCircularFoodGroupRuleTest.php
│   │   │   ├── PlanDateRangeRuleTest.php
│   │   │   ├── SingleDefaultPortionRuleTest.php
│   │   │   ├── UnitMatchesDimensionRuleTest.php
│   │   │   ├── ValidApplicabilityConditionsRuleTest.php
│   │   │   ├── ValidPhoneNumberRuleTest.php
│   │   │   └── ValueWithinIndicatorRangeRuleTest.php
│   │   └── Services/
│   │       ├── Adherence/
│   │       │   ├── AdherenceIndexCalculatorTest.php
│   │       │   ├── ConsumptionRevisionRecorderTest.php
│   │       │   ├── DataCompletenessEvaluatorTest.php
│   │       │   ├── DeviationAnalyzerTest.php
│   │       │   ├── MeasurementProgressEvaluatorTest.php
│   │       │   ├── PeriodicSummaryBuilderTest.php
│   │       │   └── ReevaluationAdvisorTest.php
│   │       ├── Administration/
│   │       │   ├── Evaluation/
│   │       │   │   ├── CalculationEvaluatorTest.php
│   │       │   │   ├── CriteriaEvaluatorTest.php
│   │       │   │   ├── EvaluationReportBuilderTest.php
│   │       │   │   └── PlanQualityEvaluatorTest.php
│   │       │   ├── BackupManagerTest.php
│   │       │   ├── DashboardMetricsTest.php
│   │       │   ├── DataQualityAnalyzerTest.php
│   │       │   ├── ReferenceDataExporterTest.php
│   │       │   └── SettingsRepositoryTest.php
│   │       ├── Calculation/
│   │       │   ├── ValueObjects/
│   │       │   │   ├── CalculationBasisTest.php
│   │       │   │   ├── CompletenessTest.php
│   │       │   │   ├── NutrientAmountTest.php
│   │       │   │   ├── NutritionTotalsTest.php
│   │       │   │   └── QuantityTest.php
│   │       │   ├── CalculationSpecVersionTest.php
│   │       │   ├── CompletenessTrackerTest.php
│   │       │   ├── DecimalMathTest.php
│   │       │   ├── EdiblePortionAdjusterTest.php
│   │       │   ├── EnergyContributionCalculatorTest.php
│   │       │   ├── FoodGroupBalanceCalculatorTest.php
│   │       │   ├── IngredientWeightResolverTest.php
│   │       │   ├── NutrientAmountCalculatorTest.php
│   │       │   ├── NutritionAggregatorTest.php
│   │       │   ├── NutritionTargetResolverTest.php
│   │       │   ├── NutritionValueSelectorTest.php
│   │       │   ├── PlanSnapshotBuilderTest.php
│   │       │   ├── PortionResolverTest.php
│   │       │   ├── RecipeAllergenResolverTest.php
│   │       │   ├── RecipeNutritionCalculatorTest.php
│   │       │   ├── RecipeScalerTest.php
│   │       │   ├── RoundingPolicyTest.php
│   │       │   ├── TargetComparatorTest.php
│   │       │   └── UnitConverterTest.php
│   │       ├── Criteria/
│   │       │   ├── ApplicableCriteriaResolverTest.php
│   │       │   ├── ConditionEvaluatorTest.php
│   │       │   ├── ConditionsAggregatorTest.php
│   │       │   ├── ConflictDetectorTest.php
│   │       │   ├── CriterionConsistencyValidatorTest.php
│   │       │   ├── CriterionSimulatorTest.php
│   │       │   └── GuidancePresenterTest.php
│   │       ├── Identity/
│   │       │   ├── AccountRetentionServiceTest.php
│   │       │   ├── ContactVerifierTest.php
│   │       │   ├── PasswordPolicyTest.php
│   │       │   └── TokenManagerTest.php
│   │       ├── PlanGeneration/
│   │       │   ├── Stages/
│   │       │   │   ├── AllergenExclusionStageTest.php
│   │       │   │   ├── BuildCandidatePoolStageTest.php
│   │       │   │   ├── CollectInputsStageTest.php
│   │       │   │   ├── ComplianceCheckStageTest.php
│   │       │   │   ├── ExplanationStageTest.php
│   │       │   │   ├── MealDistributionStageTest.php
│   │       │   │   ├── PreferenceRankingStageTest.php
│   │       │   │   ├── ResolveTargetsStageTest.php
│   │       │   │   ├── SelectionStageTest.php
│   │       │   │   └── SnapshotStageTest.php
│   │       │   ├── AlgorithmVersionTest.php
│   │       │   ├── GenerationPipelineTest.php
│   │       │   ├── InfeasibilityDiagnoserTest.php
│   │       │   └── VarietyScorerTest.php
│   │       ├── Plans/
│   │       │   ├── ActivePlanLockTest.php
│   │       │   ├── PlanDuplicatorTest.php
│   │       │   ├── PlanPdfRendererTest.php
│   │       │   ├── PlanStalenessDetectorTest.php
│   │       │   ├── PlanStatusStateMachineTest.php
│   │       │   └── PlanViewBuilderTest.php
│   │       ├── Profile/
│   │       │   ├── AgeCalculatorTest.php
│   │       │   ├── AllergyConstraintBuilderTest.php
│   │       │   ├── BmiCalculatorTest.php
│   │       │   ├── BmiInterpreterTest.php
│   │       │   └── ObservationValueValidatorTest.php
│   │       ├── Releases/
│   │       │   ├── Parsers/
│   │       │   │   ├── CsvImportParserTest.php
│   │       │   │   ├── JsonImportParserTest.php
│   │       │   │   └── XlsxImportParserTest.php
│   │       │   ├── Validators/
│   │       │   │   ├── DuplicateValidatorTest.php
│   │       │   │   ├── RangeValidatorTest.php
│   │       │   │   ├── RelationConsistencyValidatorTest.php
│   │       │   │   ├── RequiredFieldValidatorTest.php
│   │       │   │   └── UnitValidatorTest.php
│   │       │   ├── AuditRecorderTest.php
│   │       │   ├── ReleaseAuthorshipResolverTest.php
│   │       │   ├── ReleaseComparatorTest.php
│   │       │   ├── ReleaseImmutabilityGuardTest.php
│   │       │   ├── ReleaseImporterTest.php
│   │       │   ├── ReleasePublisherTest.php
│   │       │   ├── ReleaseStateMachineTest.php
│   │       │   └── ReleaseValidatorTest.php
│   │       ├── Search/
│   │       │   ├── ArabicTextNormalizerTest.php
│   │       │   ├── FoodSearchServiceTest.php
│   │       │   └── RecipeSearchServiceTest.php
│   │       └── Sync/
│   │           ├── Handlers/
│   │           │   ├── ConsumptionOperationHandlerTest.php
│   │           │   ├── ObservationOperationHandlerTest.php
│   │           │   ├── PlanNoteOperationHandlerTest.php
│   │           │   ├── PreferenceOperationHandlerTest.php
│   │           │   └── ProfileOperationHandlerTest.php
│   │           ├── Resolvers/
│   │           │   ├── ClientWinsResolverTest.php
│   │           │   ├── ManualResolutionResolverTest.php
│   │           │   ├── MergeResolverTest.php
│   │           │   └── ServerWinsResolverTest.php
│   │           ├── BundleChecksumTest.php
│   │           ├── ClientCompatibilityCheckerTest.php
│   │           ├── ClientOperationRouterTest.php
│   │           ├── ConflictPolicyRegistryTest.php
│   │           ├── IdempotencyGuardTest.php
│   │           ├── ReferenceBundleBuilderTest.php
│   │           └── ReferenceDeltaBuilderTest.php
│   ├── Pest.php   # NFR-MNT-03: unit + integration + acceptance (workflow) + server/mobile parity suites
│   └── TestCase.php   # base: RefreshDatabase, fixed Clock, Arabic locale default
├── .github/
│   └── workflows/
│       ├── ci.yml   # lint → phpstan → unit → integration → db → feature → contract
│       ├── evaluation.yml   # EVL-01,02 nightly
│       └── security.yml   # composer audit
├── .editorconfig
├── .env.example
├── .env.testing.example   # NFR-MNT-04 no real health data
├── .gitattributes
├── .gitignore
├── CODEOWNERS
├── Makefile   # make test | lint | migrate | evaluate | openapi
├── README.md
├── artisan
├── composer.json
├── composer.lock
├── docker-compose.yml   # php-fpm, nginx, mysql 8.0, redis, queue worker
├── phpstan.neon   # static analysis (Larastan, level max)
├── phpunit.xml
└── pint.json   # code style
```

## 6. Route inventory

| Route file | Routes |
|---|---|
| `routes/api/v1/account.php` | 7 |
| `routes/api/v1/member/adherence.php` | 23 |
| `routes/api/v1/member/guidance.php` | 1 |
| `routes/api/v1/member/library.php` | 19 |
| `routes/api/v1/member/plans.php` | 31 |
| `routes/api/v1/member/profile.php` | 15 |
| `routes/api/v1/member/sync.php` | 5 |
| `routes/api/v1/public.php` | 7 |
| `routes/api/v1/staff/administration.php` | 13 |
| `routes/api/v1/staff/audit.php` | 3 |
| `routes/api/v1/staff/criteria.php` | 18 |
| `routes/api/v1/staff/food-catalog.php` | 24 |
| `routes/api/v1/staff/governance.php` | 20 |
| `routes/api/v1/staff/medical-content.php` | 16 |
| `routes/api/v1/staff/recipes.php` | 24 |
| `routes/api/v1/staff/reference.php` | 25 |
| `routes/api/v1/staff/team.php` | 7 |

## 7. Schema extensions required by the requirements (not in v1.9)

The 28-table schema cannot satisfy these requirements on its own. Each gets a migration marked `[EXT]`; none exists in the SQL file yet.

| Table | Model | Needed for |
|---|---|---|
| `contact_verifications` | `IdentityAccess/ContactVerification` | AUTH-02,04 |
| `data_release_imports` | `ContentGovernance/DataReleaseImport` | REL-04;NFR-PER-03 |
| `data_release_validation_issues` | `ContentGovernance/DataReleaseValidationIssue` | REL-05 |
| `plan_snapshots` | `DietPlan/PlanSnapshot` | CAL-12;GEN-10,12,13;PLN-08 |
| `plan_meal_item_revisions` | `PlanAdherence/ConsumptionRevision` | TRK-08 |
| `unplanned_intakes` | `PlanAdherence/UnplannedIntake` | TRK-05 |
| `plan_feedback` | `PlanAdherence/PlanFeedback` | PRG-07 |
| `usability_feedback` | `PlanAdherence/UsabilityFeedback` | EVL-04 |
| `sync_operations` | `Synchronization/SyncOperation` | MOB-06,07,14;NFR-REL-02,03 |
| `system_settings` | `Administration/SystemSetting` | ADM-03 |
| `plan_quality_reviews` | `Administration/PlanQualityReview` | EVL-03 |
| `backup_runs` | `Administration/BackupRun` | ADM-04;NFR-REL-01 |

## 8. Review findings and open decisions

1. **Schema extensions.** Twelve tables are needed beyond v1.9 (§7). Decision: add them to the SQL as v1.10, or accept the migrations as the source of truth for them.
2. **Separation of duties has no author column.** `data_releases`, `recipes`, `nutrient_criteria`, `indicator_criteria` carry no `created_by`. AUTH-09 is therefore derived from `data_audit_events` (`ReleaseAuthorshipResolver`). Adding author columns would be simpler and cheaper to query.
3. **Plan item ordering.** `plan_meals.sequence_no` exists but `plan_meal_items` has no ordering column, so PLN-02 “reorder” covers meals only. Items sort by id.
4. **Meal status is derived.** TRK-02 meal status has no column; it is computed from item statuses and `MarkMealStatusAction` writes the items.
5. **Operational release pointer.** REL-12 (phase 2) has no column; it is stored as a `system_settings` entry.
6. **Password reset for phone-only accounts.** Laravel’s default `password_reset_tokens` is keyed by email, but AUTH-01 allows phone-only accounts. `contact_verifications` (purpose + channel) replaces it, also serving AUTH-02.
7. **C3 vs requirements.** The diagram has no box for sync, administration, evaluation or release governance, yet the requirements need them. They are added as three shared-kernel modules. Conversely, C3 mentions personalised recommendations and image-based discovery, which no requirement covers; both are present as `C3-ONLY` stubs you can drop.
8. **Immutability is application-level.** DAT-04/05 are enforced by `GuardsPublishedRelease`, `DataAuditEventObserver` and the absence of update/delete routes. The schema has no triggers; DB-level protection would need a restricted MySQL user or triggers (optional hardening).
9. **Deferred foreign keys.** The SQL adds two FKs to `user_health_conditions` with `ALTER TABLE` after `allergens` and `disease_stages` exist. They get their own migration (`…_000255_add_deferred_foreign_keys_…`) so a fresh `migrate` reproduces the schema exactly.
10. **Restore is console-only.** `RestoreBackupAction` is deliberately not routable (ADM-04). Backups can be requested and listed over HTTP.
11. **Client-only requirements excluded.** MOB-01, 04, 05, 08, 09, 11, 12, PRO-12, TRK-09, NFR-SEC-07, NFR-COMP-02 and NFR-MNT-01 belong to Flutter. The server supports them through the sync protocol, version check and shared golden vectors (MOB-13).

## 9. Requirement coverage

Every server-side requirement code appears in the notes of at least one file above (checked by script).

| Group | Codes | Covered | Client-only |
|---|---|---|---|
| ADM | 5 | 5 | — |
| AUD | 6 | 6 | — |
| AUTH | 12 | 12 | — |
| CAL | 12 | 12 | — |
| DAT | 7 | 7 | — |
| EVL | 5 | 5 | — |
| FOOD | 12 | 12 | — |
| GEN | 15 | 15 | — |
| MOB | 14 | 9 | MOB-01, MOB-04, MOB-05, MOB-08, MOB-09, MOB-11, MOB-12 |
| PLN | 10 | 10 | — |
| PRG | 7 | 7 | — |
| PRO | 12 | 11 | PRO-12 |
| REC | 12 | 12 | — |
| REF | 8 | 8 | — |
| REL | 12 | 12 | — |
| STD | 15 | 15 | — |
| TRK | 9 | 8 | TRK-09 |

NFR set: 24 codes, 21 covered server-side, 3 client-only (listed in §8).
