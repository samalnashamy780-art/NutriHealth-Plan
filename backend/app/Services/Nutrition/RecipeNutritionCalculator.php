<?php

namespace App\Services\Nutrition;

use App\Models\DataRelease;
use App\Models\FoodItem;
use App\Models\Recipe;
use App\Models\RecipeIngredient;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use DomainException;
use InvalidArgumentException;

final readonly class RecipeNutritionCalculator
{
    public function __construct(private NutritionCalculator $nutritionCalculator) {}

    /**
     * @param  array<int, int>  $nutrientUnits  Maps nutrient IDs to their catalog unit IDs.
     * @param  array<int, string>  $basisGramsByNutrient  Maps nutrient IDs to the exact source basis to use.
     */
    public function calculate(
        Recipe $recipe,
        array $nutrientUnits,
        array $basisGramsByNutrient,
        ?string $servings = null,
    ): NutritionCalculation {
        if ($nutrientUnits === []
            || array_diff_key($nutrientUnits, $basisGramsByNutrient) !== []
            || array_diff_key($basisGramsByNutrient, $nutrientUnits) !== []) {
            throw new InvalidArgumentException('Each requested nutrient must specify its unit and source basis.');
        }

        foreach ($basisGramsByNutrient as $basisGrams) {
            if (BigDecimal::of($basisGrams)->compareTo('0') <= 0) {
                throw new InvalidArgumentException('Nutrient source bases must be greater than zero.');
            }
        }

        $recipe->loadMissing([
            'release',
            'ingredients.foodItem.release',
            'ingredients.foodItem.nutrientValues.nutrient',
        ]);

        $release = $recipe->release;
        if ($recipe->approval_status !== 'approved' || ! $recipe->is_active
            || ! $release instanceof DataRelease || $release->release_status !== 'published'
            || (int) $recipe->data_release_id !== (int) $release->data_release_id) {
            throw new DomainException('Only approved, active recipes from published releases can be calculated.');
        }

        $ingredients = $recipe->ingredients->sortBy('sequence_no')->values();
        if ($ingredients->isEmpty()) {
            throw new DomainException('A recipe must have ingredients before it can be calculated.');
        }

        $components = [];
        foreach ($ingredients as $ingredient) {
            if (! $ingredient instanceof RecipeIngredient) {
                throw new InvalidArgumentException('Recipe ingredients must be RecipeIngredient models.');
            }
            if ((int) $ingredient->recipe_id !== (int) $recipe->recipe_id) {
                throw new DomainException('A recipe ingredient does not belong to the supplied recipe.');
            }

            $foodItem = $ingredient->foodItem;
            if (! $foodItem instanceof FoodItem) {
                throw new DomainException('A recipe ingredient food item is unavailable.');
            }

            $values = $foodItem->nutrientValues->filter(function ($value) use (
                $basisGramsByNutrient,
                $foodItem,
                $ingredient,
            ): bool {
                $nutrientId = (int) $value->nutrient_id;

                return array_key_exists($nutrientId, $basisGramsByNutrient)
                    && (int) $value->food_item_id === (int) $foodItem->food_item_id
                    && (int) $value->data_release_id === (int) $foodItem->data_release_id
                    && $value->food_state === $ingredient->food_state
                    && BigDecimal::of((string) $value->basis_g)
                        ->compareTo($basisGramsByNutrient[$nutrientId]) === 0;
            });

            $components[] = NutritionComponent::fromFoodItem(
                foodItem: $foodItem,
                foodState: $ingredient->food_state,
                weightGrams: (string) $ingredient->weight_g,
                values: $values,
            );
        }

        $calculation = $this->nutritionCalculator->calculate($components, $nutrientUnits);

        if ($servings === null) {
            return $calculation;
        }

        $requestedServings = BigDecimal::of($servings);
        $yieldServings = BigDecimal::of((string) $recipe->yield_servings);
        if ($requestedServings->compareTo('0') <= 0 || $yieldServings->compareTo('0') <= 0) {
            throw new InvalidArgumentException('Requested servings and recipe yield must be greater than zero.');
        }

        $factor = $requestedServings->dividedBy(
            $yieldServings,
            UnitConverter::SCALE,
            RoundingMode::HalfUp,
        );

        return $calculation->scaledBy((string) $factor);
    }
}
