<?php

namespace App\Services\Nutrition;

use App\Models\DataRelease;
use App\Models\FoodItem;
use App\Models\FoodNutrientValue;
use App\Models\Nutrient;
use Brick\Math\BigDecimal;
use DomainException;
use InvalidArgumentException;

final readonly class NutritionComponent
{
    public int $dataReleaseId;

    /** @var array<int, NutrientValueInput> */
    public array $nutrientValues;

    /**
     * @param  iterable<NutrientValueInput>  $nutrientValues
     */
    public function __construct(
        public int $foodItemId,
        DataRelease $release,
        public string $foodState,
        public string $weightGrams,
        iterable $nutrientValues,
    ) {
        if ($foodItemId <= 0 || (int) $release->data_release_id <= 0
            || BigDecimal::of($weightGrams)->compareTo('0') <= 0) {
            throw new InvalidArgumentException('Nutrition components need positive identifiers and weight.');
        }

        if ($release->release_status !== 'published') {
            throw new DomainException('Only published data releases can be used for nutrition calculations.');
        }

        $this->dataReleaseId = (int) $release->data_release_id;

        $values = [];
        foreach ($nutrientValues as $value) {
            if (! $value instanceof NutrientValueInput
                || $value->foodItemId !== $foodItemId
                || $value->dataReleaseId !== $this->dataReleaseId
                || $value->foodState !== $foodState) {
                throw new InvalidArgumentException('Nutrient inputs must match the component food, state, and release.');
            }

            if (isset($values[$value->nutrientId])) {
                throw new InvalidArgumentException('Select one nutrient basis for each component nutrient.');
            }

            $values[$value->nutrientId] = $value;
        }

        $this->nutrientValues = $values;
    }

    /**
     * @param  iterable<FoodNutrientValue>  $values
     */
    public static function fromFoodItem(
        FoodItem $foodItem,
        string $foodState,
        string $weightGrams,
        iterable $values,
    ): self {
        if (! $foodItem->is_active) {
            throw new DomainException('Inactive food items cannot be used for new nutrition calculations.');
        }

        $release = $foodItem->release;
        if (! $release instanceof DataRelease) {
            throw new DomainException('The food item data release is unavailable.');
        }
        if ((int) $foodItem->data_release_id !== (int) $release->data_release_id) {
            throw new DomainException('The food item and its loaded data release do not match.');
        }

        $nutrientInputs = [];
        foreach ($values as $value) {
            if (! $value instanceof FoodNutrientValue) {
                throw new InvalidArgumentException('Food nutrient values must be FoodNutrientValue models.');
            }

            $value->loadMissing('nutrient');
            $nutrient = $value->nutrient;
            if (! $nutrient instanceof Nutrient) {
                throw new DomainException('The nutrient catalog unit is unavailable.');
            }

            $nutrientInputs[] = new NutrientValueInput(
                foodItemId: (int) $value->food_item_id,
                nutrientId: (int) $value->nutrient_id,
                unitId: (int) $nutrient->unit_id,
                foodState: $value->food_state,
                dataReleaseId: (int) $value->data_release_id,
                amount: (string) $value->nutrient_amount,
                basisGrams: (string) $value->basis_g,
            );
        }

        return new self(
            foodItemId: (int) $foodItem->food_item_id,
            release: $release,
            foodState: $foodState,
            weightGrams: $weightGrams,
            nutrientValues: $nutrientInputs,
        );
    }
}
