<?php

namespace App\Services\Criteria;

use App\Models\MeasurementUnit;
use Brick\Math\BigDecimal;
use InvalidArgumentException;

final readonly class IndicatorObservationValue
{
    public function __construct(
        public int $healthIndicatorId,
        public string $indicatorCode,
        public string $valueKind,
        public ?string $numericValue,
        public ?string $textValue,
        public ?MeasurementUnit $unit,
    ) {
        if ($healthIndicatorId <= 0 || $indicatorCode === '') {
            throw new InvalidArgumentException('Indicator observations need a valid identifier and code.');
        }

        if ($valueKind === 'numeric') {
            if ($numericValue === null || $textValue !== null || $unit === null) {
                throw new InvalidArgumentException('Numeric observations need a numeric value and unit only.');
            }

            BigDecimal::of($numericValue);
        } elseif ($valueKind === 'text') {
            if ($textValue === null || $numericValue !== null || $unit !== null) {
                throw new InvalidArgumentException('Text observations need a text value and no unit.');
            }
        } else {
            throw new InvalidArgumentException('Unsupported indicator value kind.');
        }
    }
}
