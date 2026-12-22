<?php

namespace App\Services\Nutrition;

use App\Models\DataRelease;
use App\Models\FoodItem;
use App\Models\FoodPortion;
use App\Models\MeasurementUnit;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use DomainException;
use InvalidArgumentException;

final readonly class FoodWeightCalculator
{
    public const ALGORITHM_VERSION = 'food-weight-v1';

    public function __construct(private UnitConverter $unitConverter) {}

    /**
     * @param  iterable<FoodPortion>  $portions
     */
    public function gramsFromAmount(
        FoodItem $foodItem,
        DataRelease $release,
        string $foodState,
        string|int $quantity,
        MeasurementUnit $quantityUnit,
        MeasurementUnit $gramUnit,
        iterable $portions,
    ): string {
        if (! $foodItem->is_active) {
            throw new DomainException('Inactive food items cannot be used for new nutrition calculations.');
        }

        if ($release->release_status !== 'published') {
            throw new DomainException('Only published data releases can be used for food portions.');
        }

        $dataReleaseId = (int) $release->data_release_id;
        if ($dataReleaseId <= 0 || (int) $foodItem->data_release_id !== $dataReleaseId) {
            throw new DomainException('The food item and portion must use the same published data release.');
        }

        $foodItemId = (int) $foodItem->food_item_id;
        $quantityValue = BigDecimal::of((string) $quantity);

        if ($quantityValue->compareTo('0') <= 0) {
            throw new InvalidArgumentException('Food quantity must be greater than zero.');
        }

        if ($quantityUnit->dimension === 'mass') {
            if ($gramUnit->dimension !== 'mass') {
                throw new InvalidArgumentException('The gram unit must have the mass dimension.');
            }

            return $this->unitConverter->convert((string) $quantityValue, $quantityUnit, $gramUnit);
        }

        $matchingPortions = [];
        foreach ($portions as $portion) {
            if (! $portion instanceof FoodPortion) {
                throw new InvalidArgumentException('Food portions must be FoodPortion models.');
            }

            if ((int) $portion->food_item_id === $foodItemId
                && (int) $portion->data_release_id === $dataReleaseId
                && (int) $portion->unit_id === (int) $quantityUnit->unit_id
                && $portion->food_state === $foodState) {
                $matchingPortions[] = $portion;
            }
        }

        if ($matchingPortions === []) {
            throw new DomainException('No traceable portion exists for this food, unit, state, and release.');
        }

        $exact = array_values(array_filter(
            $matchingPortions,
            fn (FoodPortion $portion): bool => BigDecimal::of((string) $portion->portion_quantity)
                ->compareTo((string) $quantityValue) === 0,
        ));

        if (count($exact) === 1) {
            return (string) BigDecimal::of((string) $exact[0]->grams_equivalent)
                ->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);
        }

        if (count($exact) > 1) {
            throw new DomainException('More than one exact food portion matches the requested quantity.');
        }

        $gramsPerUnit = BigDecimal::of((string) $matchingPortions[0]->grams_equivalent)
            ->dividedBy(
                (string) $matchingPortions[0]->portion_quantity,
                UnitConverter::SCALE,
                RoundingMode::HalfUp,
            );

        foreach (array_slice($matchingPortions, 1) as $portion) {
            $candidate = BigDecimal::of((string) $portion->grams_equivalent)
                ->dividedBy(
                    (string) $portion->portion_quantity,
                    UnitConverter::SCALE,
                    RoundingMode::HalfUp,
                );

            if ($candidate->compareTo($gramsPerUnit) !== 0) {
                throw new DomainException('Food portions for this unit have conflicting gram equivalents.');
            }
        }

        return (string) $quantityValue
            ->multipliedBy($gramsPerUnit)
            ->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);
    }
}
