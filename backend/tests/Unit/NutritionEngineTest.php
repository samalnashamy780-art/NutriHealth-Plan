<?php

use App\Models\DataRelease;
use App\Models\FoodItem;
use App\Models\FoodNutrientValue;
use App\Models\FoodPortion;
use App\Models\IndicatorCriterion;
use App\Models\MeasurementUnit;
use App\Models\Nutrient;
use App\Models\NutrientCriterion;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use App\Services\Criteria\ApplicabilityStatus;
use App\Services\Criteria\CriteriaEvaluator;
use App\Services\Criteria\CriterionContext;
use App\Services\Criteria\IndicatorObservationValue;
use App\Services\Criteria\NutrientIntake;
use App\Services\Nutrition\EnergyContributionCalculator;
use App\Services\Nutrition\FoodWeightCalculator;
use App\Services\Nutrition\NutrientValueInput;
use App\Services\Nutrition\NutritionCalculator;
use App\Services\Nutrition\NutritionComponent;
use App\Services\Nutrition\RecipeNutritionCalculator;
use App\Services\Nutrition\UnitConverter;
use Illuminate\Database\Eloquent\Collection as EloquentCollection;
use Tests\TestCase;

uses(TestCase::class);

function nutritionTestUnit(
    int $id,
    string $code,
    string $dimension,
    string $baseCode,
    string $factor,
): MeasurementUnit {
    $unit = new MeasurementUnit([
        'unit_code' => $code,
        'dimension' => $dimension,
        'base_unit_code' => $baseCode,
        'factor_to_base' => $factor,
        'symbol' => $code,
    ]);
    $unit->setAttribute('unit_id', $id);

    return $unit;
}

function nutritionTestRelease(string $status = 'published', int $id = 10): DataRelease
{
    $release = new DataRelease;
    $release->setAttribute('data_release_id', $id);
    $release->setAttribute('release_status', $status);

    return $release;
}

function nutritionTestFoodItem(int $id = 7, int $releaseId = 10): FoodItem
{
    $foodItem = new FoodItem([
        'name_ar' => 'صنف اختبار',
        'data_release_id' => $releaseId,
        'is_active' => true,
    ]);
    $foodItem->setAttribute('food_item_id', $id);
    $foodItem->setRelation('release', nutritionTestRelease(id: $releaseId));

    return $foodItem;
}

function nutritionTestNutrientCriterion(array $attributes = []): NutrientCriterion
{
    $criterion = new NutrientCriterion;
    $criterion->setAttribute('data_release_id', 10);
    $criterion->setAttribute('nutrient_id', 50);
    $criterion->setAttribute('review_status', 'approved');
    $criterion->setAttribute('conditions_match', 'all');
    $criterion->setAttribute('applicability_conditions', null);

    foreach ($attributes as $key => $value) {
        $criterion->setAttribute($key, $value);
    }

    return $criterion;
}

function nutritionTestIndicatorCriterion(array $attributes = []): IndicatorCriterion
{
    $criterion = new IndicatorCriterion;
    $criterion->setAttribute('data_release_id', 10);
    $criterion->setAttribute('health_indicator_id', 30);
    $criterion->setAttribute('review_status', 'approved');

    foreach ($attributes as $key => $value) {
        $criterion->setAttribute($key, $value);
    }

    return $criterion;
}

test('unit conversion uses exact decimal factors and rejects incompatible units', function () {
    $converter = new UnitConverter;
    $gram = nutritionTestUnit(1, 'G', 'mass', 'G', '1');
    $kilogram = nutritionTestUnit(2, 'KG', 'mass', 'G', '1000');
    $milliliter = nutritionTestUnit(3, 'ML', 'volume', 'ML', '1');

    expect($converter->convert('1.25', $kilogram, $gram))->toBe('1250.00000000');

    expect(fn () => $converter->convert('1', $kilogram, $milliliter))
        ->toThrow(DomainException::class);
});

test('household portions are food-, state-, and release-specific', function () {
    $cup = nutritionTestUnit(3, 'CUP', 'volume', 'CUP', '1');
    $gram = nutritionTestUnit(1, 'G', 'mass', 'G', '1');
    $portion = new FoodPortion([
        'food_item_id' => 7,
        'unit_id' => 3,
        'portion_quantity' => '0.5',
        'food_state' => 'raw',
        'grams_equivalent' => '80',
        'data_release_id' => 10,
    ]);

    $calculator = new FoodWeightCalculator(new UnitConverter);
    $foodItem = nutritionTestFoodItem();
    expect($calculator->gramsFromAmount($foodItem, nutritionTestRelease(), 'raw', '1', $cup, $gram, [$portion]))
        ->toBe('160.00000000');

    expect(fn () => $calculator->gramsFromAmount($foodItem, nutritionTestRelease(), 'cooked', '1', $cup, $gram, [$portion]))
        ->toThrow(DomainException::class);
});

test('nutrient amounts preserve explicit zero and mark missing data unknown', function () {
    $calculator = new NutritionCalculator;
    $first = new NutritionComponent(1, nutritionTestRelease(id: 10), 'raw', '200', [
        new NutrientValueInput(1, 50, 5, 'raw', 10, '10', '100'),
        new NutrientValueInput(1, 51, 6, 'raw', 10, '0', '100'),
    ]);
    $second = new NutritionComponent(2, nutritionTestRelease(id: 11), 'raw', '50', [
        new NutrientValueInput(2, 50, 5, 'raw', 11, '8', '100'),
    ]);

    $result = $calculator->calculate([$first, $second], [50 => 5, 51 => 6]);
    $serving = $result->scaledBy('0.25');

    expect($result->nutrients[50]->amount)->toBe('24.00000000')
        ->and($result->algorithmVersion)->toBe(NutritionCalculator::ALGORITHM_VERSION)
        ->and($serving->nutrients[50]->amount)->toBe('6.00000000')
        ->and($serving->algorithmVersion)->toBe(NutritionCalculator::ALGORITHM_VERSION)
        ->and($result->nutrients[50]->isComplete())->toBeTrue()
        ->and($result->nutrients[51]->amount)->toBeNull()
        ->and($result->nutrients[51]->knownSubtotal)->toBe('0.00000000')
        ->and($result->nutrients[51]->missingFoodItemIds)->toBe([2])
        ->and($result->isComplete())->toBeFalse();
});

test('nutrient inputs cannot silently fall back across food states', function () {
    $value = new NutrientValueInput(1, 50, 5, 'cooked', 10, '10', '100');

    expect(fn () => new NutritionComponent(1, nutritionTestRelease(id: 10), 'raw', '100', [$value]))
        ->toThrow(InvalidArgumentException::class);
});

test('food nutrient models map into calculation components without losing lineage', function () {
    $foodItem = nutritionTestFoodItem(id: 1);

    $nutrient = new Nutrient(['nutrient_code' => 'TEST_NUTRIENT', 'unit_id' => 5]);
    $value = new FoodNutrientValue([
        'food_item_id' => 1,
        'nutrient_id' => 50,
        'food_state' => 'raw',
        'nutrient_amount' => '12.5',
        'basis_g' => '100',
        'data_release_id' => 10,
    ]);
    $value->setRelation('nutrient', $nutrient);

    $component = NutritionComponent::fromFoodItem($foodItem, 'raw', '200', [$value]);

    expect($component->dataReleaseId)->toBe(10)
        ->and($component->nutrientValues[50]->unitId)->toBe(5)
        ->and($component->nutrientValues[50]->amount)->toBe('12.50000000');
});

test('recipe nutrition uses each ingredient state and scales to the requested servings', function () {
    $nutrient = new Nutrient(['nutrient_code' => 'TEST_NUTRIENT', 'unit_id' => 5]);
    $ingredients = [];
    foreach ([10, 20] as $index => $amount) {
        $foodItem = nutritionTestFoodItem(id: $index + 1, releaseId: 11);
        $value = new FoodNutrientValue([
            'food_item_id' => $index + 1,
            'nutrient_id' => 50,
            'food_state' => 'raw',
            'nutrient_amount' => (string) $amount,
            'basis_g' => '100',
            'data_release_id' => 11,
        ]);
        $value->setRelation('nutrient', $nutrient);
        $foodItem->setRelation('nutrientValues', new EloquentCollection([$value]));

        $ingredient = new RecipeIngredient([
            'recipe_id' => 90,
            'sequence_no' => $index + 1,
            'food_item_id' => $index + 1,
            'weight_g' => '100',
            'food_state' => 'raw',
        ]);
        $ingredient->setRelation('foodItem', $foodItem);
        $ingredients[] = $ingredient;
    }

    $recipe = new Recipe([
        'data_release_id' => 10,
        'approval_status' => 'approved',
        'is_active' => true,
        'yield_servings' => '2',
    ]);
    $recipe->setAttribute('recipe_id', 90);
    $recipe->setRelation('release', nutritionTestRelease(id: 10));
    $recipe->setRelation('ingredients', new EloquentCollection($ingredients));

    $result = (new RecipeNutritionCalculator(new NutritionCalculator))->calculate(
        $recipe,
        [50 => 5],
        [50 => '100'],
        '1',
    );

    expect($result->nutrients[50]->amount)->toBe('15.00000000')
        ->and($result->nutrients[50]->isComplete())->toBeTrue();
});

test('nutrition calculations reject draft reference data', function () {
    expect(fn () => new NutritionComponent(1, nutritionTestRelease('draft'), 'raw', '100', []))
        ->toThrow(DomainException::class);
});

test('energy calculation requires explicit factors and reports source discrepancy', function () {
    $result = (new EnergyContributionCalculator)->calculate(
        ['protein' => '10', 'fat' => '5'],
        ['protein' => '4', 'fat' => '9'],
        '90',
    );

    expect($result->calculatedEnergyKcal)->toBe('85.00000000')
        ->and($result->differenceFromSourceKcal)->toBe('-5.00000000')
        ->and($result->kcalPerGramFactors)->toBe(['protein' => '4', 'fat' => '9'])
        ->and($result->algorithmVersion)->toBe(EnergyContributionCalculator::ALGORITHM_VERSION);
});

test('nutrient applicability combines indicator conditions with three-valued logic', function () {
    $milligram = nutritionTestUnit(4, 'MG', 'mass', 'G', '0.001');
    $gram = nutritionTestUnit(1, 'G', 'mass', 'G', '1');
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'numeric', '2000', null, $milligram);
    $criterion = nutritionTestNutrientCriterion([
        'conditions_match' => 'all',
        'applicability_conditions' => [
            ['attribute' => 'health_indicator', 'code' => 'MARKER_A', 'operator' => 'gt', 'value' => '1.5', 'unit_code' => 'G'],
            ['attribute' => 'health_indicator', 'code' => 'MARKER_B', 'operator' => 'eq', 'value' => '1'],
        ],
    ]);
    $context = new CriterionContext(
        ageMonths: 360,
        sex: 'female',
        physiologicalState: 'none',
        observationsByCode: ['MARKER_A' => $observation],
        unitsByCode: ['G' => $gram],
    );
    $evaluator = new CriteriaEvaluator(new UnitConverter);

    $result = $evaluator->evaluateNutrient($criterion, nutritionTestRelease(), $context, null, null);

    expect($result->applicability)->toBe(ApplicabilityStatus::Unknown)
        ->and($result->algorithmVersion)->toBe('criteria-evaluation-v1')
        ->and($result->reason)->toContain('MARKER_B');
});

test('any applicability conditions can succeed despite another unknown observation', function () {
    $criterion = nutritionTestNutrientCriterion([
        'conditions_match' => 'any',
        'applicability_conditions' => [
            ['attribute' => 'health_indicator', 'code' => 'MARKER_A', 'operator' => 'eq', 'value' => 'yes'],
            ['attribute' => 'health_indicator', 'code' => 'MARKER_B', 'operator' => 'eq', 'value' => 'yes'],
        ],
    ]);
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'text', null, 'yes', null);
    $context = new CriterionContext(null, null, null, ['MARKER_A' => $observation]);
    $result = (new CriteriaEvaluator(new UnitConverter))->evaluateNutrient(
        $criterion,
        nutritionTestRelease(),
        $context,
        null,
        null,
    );

    expect($result->applicability)->toBe(ApplicabilityStatus::Applicable);
});

test('a failed condition makes a criterion not applicable even when profile data is unknown', function () {
    $criterion = nutritionTestNutrientCriterion([
        'age_min_months' => 240,
        'applicability_conditions' => [
            ['attribute' => 'health_indicator', 'code' => 'MARKER_A', 'operator' => 'eq', 'value' => 'yes'],
        ],
    ]);
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'text', null, 'no', null);
    $context = new CriterionContext(null, null, null, ['MARKER_A' => $observation]);
    $result = (new CriteriaEvaluator(new UnitConverter))->evaluateNutrient(
        $criterion,
        nutritionTestRelease(),
        $context,
        null,
        null,
    );

    expect($result->applicability)->toBe(ApplicabilityStatus::NotApplicable);
});

test('disease criteria require a matching member condition and stage', function () {
    $criterion = nutritionTestIndicatorCriterion([
        'health_condition_id' => 8,
        'disease_stage_id' => 15,
        'value_kind' => 'text',
        'expected_text' => 'stable',
    ]);
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'text', null, 'stable', null);
    $evaluator = new CriteriaEvaluator(new UnitConverter);

    $matched = $evaluator->evaluateIndicator(
        $criterion,
        nutritionTestRelease(),
        new CriterionContext(null, null, null, healthConditionStages: [8 => 15]),
        $observation,
        null,
    );
    $unknownStage = $evaluator->evaluateIndicator(
        $criterion,
        nutritionTestRelease(),
        new CriterionContext(null, null, null, healthConditionStages: [8 => null]),
        $observation,
        null,
    );
    $missingCondition = $evaluator->evaluateIndicator(
        $criterion,
        nutritionTestRelease(),
        new CriterionContext(null, null, null, healthConditionStages: []),
        $observation,
        null,
    );

    expect($matched->applicability)->toBe(ApplicabilityStatus::Applicable)
        ->and($unknownStage->applicability)->toBe(ApplicabilityStatus::Unknown)
        ->and($missingCondition->applicability)->toBe(ApplicabilityStatus::NotApplicable);
});

test('numeric indicator evaluation converts units and respects exclusive bounds', function () {
    $milligram = nutritionTestUnit(4, 'MG', 'mass', 'G', '0.001');
    $gram = nutritionTestUnit(1, 'G', 'mass', 'G', '1');
    $criterion = nutritionTestIndicatorCriterion([
        'value_kind' => 'numeric',
        'unit_id' => 1,
        'value_min' => '2',
        'min_inclusive' => false,
        'value_max' => '4',
        'max_inclusive' => true,
    ]);
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'numeric', '2000', null, $milligram);
    $result = (new CriteriaEvaluator(new UnitConverter))->evaluateIndicator(
        $criterion,
        nutritionTestRelease(),
        new CriterionContext(null, null, null),
        $observation,
        $gram,
    );

    expect($result->applicability)->toBe(ApplicabilityStatus::Applicable)
        ->and($result->finding)->toBe('outside_bounds');
});

test('text indicator evaluation compares exact expected text', function () {
    $criterion = nutritionTestIndicatorCriterion([
        'value_kind' => 'text',
        'expected_text' => 'detected',
        'unit_id' => null,
    ]);
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'text', null, 'detected', null);
    $result = (new CriteriaEvaluator(new UnitConverter))->evaluateIndicator(
        $criterion,
        nutritionTestRelease(),
        new CriterionContext(null, null, null),
        $observation,
        null,
    );

    expect($result->finding)->toBe('matches');
});

test('nutrient comparison requires matching basis and uses published criteria', function () {
    $milligram = nutritionTestUnit(4, 'MG', 'mass', 'G', '0.001');
    $gram = nutritionTestUnit(1, 'G', 'mass', 'G', '1');
    $criterion = nutritionTestNutrientCriterion([
        'unit_id' => 1,
        'value_basis' => 'per_day',
        'intake_reference_type' => 'rda',
        'target_value' => '10',
    ]);
    $evaluator = new CriteriaEvaluator(new UnitConverter);
    $context = new CriterionContext(360, 'female', 'none');

    $comparison = $evaluator->evaluateNutrient(
        $criterion,
        nutritionTestRelease(),
        $context,
        new NutrientIntake(50, '8000', $milligram, 'per_day'),
        $gram,
    );
    $wrongBasis = $evaluator->evaluateNutrient(
        $criterion,
        nutritionTestRelease(),
        $context,
        new NutrientIntake(50, '8000', $milligram, 'per_week'),
        $gram,
    );

    expect($comparison->finding)->toBe('below_target')
        ->and($wrongBasis->finding)->toBe('unknown')
        ->and($wrongBasis->reason)->toContain('different value bases');
});

test('draft criteria and unpublished releases are not evaluable', function () {
    $criterion = nutritionTestIndicatorCriterion([
        'review_status' => 'draft',
        'value_kind' => 'text',
        'expected_text' => 'detected',
    ]);
    $observation = new IndicatorObservationValue(30, 'MARKER_A', 'text', null, 'detected', null);

    expect(fn () => (new CriteriaEvaluator(new UnitConverter))->evaluateIndicator(
        $criterion,
        nutritionTestRelease(),
        new CriterionContext(null, null, null),
        $observation,
        null,
    ))->toThrow(DomainException::class);
});
