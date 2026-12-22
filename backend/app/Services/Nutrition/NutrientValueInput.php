<?php

namespace App\Services\Nutrition;

use Brick\Math\BigDecimal;
use InvalidArgumentException;

final readonly class NutrientValueInput
{
    public function __construct(
        public int $foodItemId,
        public int $nutrientId,
        public int $unitId,
        public string $foodState,
        public int $dataReleaseId,
        public string $amount,
        public string $basisGrams,
    ) {
        if ($foodItemId <= 0 || $nutrientId <= 0 || $unitId <= 0 || $dataReleaseId <= 0) {
            throw new InvalidArgumentException('Nutrient input identifiers must be positive.');
        }

        if (BigDecimal::of($amount)->compareTo('0') < 0
            || BigDecimal::of($basisGrams)->compareTo('0') <= 0) {
            throw new InvalidArgumentException('Nutrient amounts must be non-negative with a positive basis.');
        }
    }
}
