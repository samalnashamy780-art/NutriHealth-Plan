<?php

namespace App\Services\Nutrition;

final readonly class NutrientAmountResult
{
    /**
     * @param  list<int>  $missingFoodItemIds
     */
    public function __construct(
        public int $nutrientId,
        public int $unitId,
        public ?string $amount,
        public string $knownSubtotal,
        public array $missingFoodItemIds,
    ) {}

    public function isComplete(): bool
    {
        return $this->missingFoodItemIds === [];
    }
}
