<?php

namespace App\Services\Criteria;

use App\Models\MeasurementUnit;
use Brick\Math\BigDecimal;
use InvalidArgumentException;

final readonly class NutrientIntake
{
    public function __construct(
        public int $nutrientId,
        public ?string $amount,
        public MeasurementUnit $unit,
        public string $valueBasis,
    ) {
        if ($nutrientId <= 0 || $valueBasis === '') {
            throw new InvalidArgumentException('Nutrient intake needs an identifier and value basis.');
        }

        if ($amount !== null) {
            if (BigDecimal::of($amount)->compareTo('0') < 0) {
                throw new InvalidArgumentException('Nutrient intake cannot be negative.');
            }
        }
    }
}
