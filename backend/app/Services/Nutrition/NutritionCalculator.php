<?php

namespace App\Services\Nutrition;

use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use InvalidArgumentException;

final class NutritionCalculator
{
    public const ALGORITHM_VERSION = 'nutrition-calculation-v1';

    /**
     * @param  list<NutritionComponent>  $components
     * @param  array<int, int>  $nutrientUnits  Maps nutrient IDs to their canonical unit IDs.
     */
    public function calculate(array $components, array $nutrientUnits): NutritionCalculation
    {
        if ($components === [] || $nutrientUnits === []) {
            throw new InvalidArgumentException('At least one component and one nutrient are required.');
        }

        foreach ($components as $component) {
            if (! $component instanceof NutritionComponent) {
                throw new InvalidArgumentException('Components must be NutritionComponent values.');
            }
        }

        $results = [];
        foreach ($nutrientUnits as $nutrientId => $unitId) {
            if (! is_int($nutrientId) || $nutrientId <= 0 || ! is_int($unitId) || $unitId <= 0) {
                throw new InvalidArgumentException('Nutrient unit mappings must use positive integer identifiers.');
            }

            $knownSubtotal = BigDecimal::zero();
            $missingFoodItemIds = [];

            foreach ($components as $component) {
                $value = $component->nutrientValues[$nutrientId] ?? null;

                if ($value === null) {
                    $missingFoodItemIds[] = $component->foodItemId;

                    continue;
                }

                if ($value->unitId !== $unitId) {
                    throw new InvalidArgumentException('Nutrient values must use the nutrient catalog unit.');
                }

                $knownSubtotal = $knownSubtotal->plus(
                    BigDecimal::of($value->amount)
                        ->multipliedBy($component->weightGrams)
                        ->dividedBy($value->basisGrams, UnitConverter::SCALE, RoundingMode::HalfUp),
                );
            }

            $knownSubtotal = $knownSubtotal->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);

            $results[$nutrientId] = new NutrientAmountResult(
                nutrientId: $nutrientId,
                unitId: $unitId,
                amount: $missingFoodItemIds === [] ? (string) $knownSubtotal : null,
                knownSubtotal: (string) $knownSubtotal,
                missingFoodItemIds: $missingFoodItemIds,
            );
        }

        return new NutritionCalculation($results);
    }
}
