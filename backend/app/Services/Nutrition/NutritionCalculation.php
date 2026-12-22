<?php

namespace App\Services\Nutrition;

use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use InvalidArgumentException;

final readonly class NutritionCalculation
{
    /** @param array<int, NutrientAmountResult> $nutrients */
    public function __construct(
        public array $nutrients,
        public string $algorithmVersion = NutritionCalculator::ALGORITHM_VERSION,
    ) {}

    public function isComplete(): bool
    {
        foreach ($this->nutrients as $nutrient) {
            if (! $nutrient->isComplete()) {
                return false;
            }
        }

        return true;
    }

    public function scaledBy(string $factor): self
    {
        $scale = BigDecimal::of($factor);
        if ($scale->compareTo('0') <= 0) {
            throw new InvalidArgumentException('A nutrition result can only be scaled by a positive factor.');
        }

        $nutrients = [];
        foreach ($this->nutrients as $nutrientId => $result) {
            $knownSubtotal = BigDecimal::of($result->knownSubtotal)
                ->multipliedBy($scale)
                ->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);
            $amount = $result->amount === null
                ? null
                : (string) BigDecimal::of($result->amount)
                    ->multipliedBy($scale)
                    ->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);

            $nutrients[$nutrientId] = new NutrientAmountResult(
                nutrientId: $result->nutrientId,
                unitId: $result->unitId,
                amount: $amount,
                knownSubtotal: (string) $knownSubtotal,
                missingFoodItemIds: $result->missingFoodItemIds,
            );
        }

        return new self($nutrients, $this->algorithmVersion);
    }
}
