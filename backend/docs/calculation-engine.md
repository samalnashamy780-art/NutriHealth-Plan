# Nutrition Calculation and Criteria Evaluation

The backend calculation services are deterministic domain logic for future plan and evaluation workflows. They do not generate medical recommendations and do not read draft reference data.

## Nutrition calculations

- `UnitConverter` converts only units with the same physical dimension and shared base unit. Decimal conversion uses scale 8 and round-half-up.
- `FoodWeightCalculator` converts mass directly to the configured gram unit. Volume/count inputs require a matching food item, unit, food state, and published data release in `food_portions`. Conflicting portion ratios fail explicitly.
- `NutritionComponent::fromFoodItem` maps selected `food_nutrient_values` to calculation inputs while checking food activity, release publication, nutrient unit, state, and release lineage.
- `NutritionCalculator` computes each requested nutrient as `nutrient_amount * weight_g / basis_g`, then aggregates components. Callers must select one exact `basis_g` record for each food/nutrient/state/release; no basis or food-state fallback is performed.
- A missing nutrient record is unknown, not zero. Results expose a known subtotal and missing food IDs, while the total amount is `null` until all components have data. An explicit zero record remains a known zero.
- `RecipeNutritionCalculator` requires an active, approved recipe in a published release and active ingredient foods from published releases. It uses each ingredient's stored `weight_g` and exact food state; optional servings scale the recipe total by requested servings over `yield_servings`.
- `NutritionCalculation::scaledBy` supports portions and higher-level totals. Results use algorithm version `nutrition-calculation-v1`; food weight conversion is `food-weight-v1`.
- `EnergyContributionCalculator` accepts explicit nutrient grams and an explicit kcal-per-gram factor for each nutrient. It reports calculated energy, known subtotal, and the difference from source energy, but does not choose or default to a factor set. Its version is `macro-energy-v1`.

All decimal outputs use eight fractional digits and half-up rounding. Inputs and factor maps must be retained by callers when results are persisted so a calculation can be reproduced.

## Criteria evaluation

- Only approved criteria from their matching published release can be evaluated.
- Demographic, current health-condition, and disease-stage applicability is evaluated separately from numeric findings. Missing profile or condition data yields `unknown`; a known mismatch yields `not_applicable`.
- Nutrient `applicability_conditions` are a flat list of health-indicator comparisons. `all` and `any` use three-valued logic: a known failure decides `all`, a known success decides `any`, otherwise missing observations remain `unknown`.
- Numeric indicator criteria convert compatible units and respect inclusive/exclusive bounds. Text criteria use exact equality. Missing observations or incompatible units remain explicitly unknown.
- Nutrient comparisons require matching nutrient, value basis, and compatible units. Findings describe numeric relation to the stored criterion; they are not clinical interpretations.
- The caller supplies the member's current conditions and the observations selected for evaluation. The schema defines no observation freshness policy, so callers must not silently treat stale or absent observations as current.
- Evaluation results use algorithm version `criteria-evaluation-v1`.

## Deliberate scope limits

- CAL-08 group-balance weights and CAL-11 individualized energy/clinical target policy are deferred by project decision until authoritative policies and sources are supplied.
- CAL-03 edible-portion adjustment cannot be computed from the current schema because it has no edible-fraction field. No schema extension or inferred fraction is used.
- CAL-07 factor values are caller-provided; the project has not selected an authoritative factor set.
- CAL-12 persistence of plan-item nutrient/target snapshots belongs with the plan workflows in P10.
- No authoritative nutrient facts or clinical reference values are present in the test fixtures. Engine tests use synthetic values only.
