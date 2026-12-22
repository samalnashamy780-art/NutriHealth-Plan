<?php

namespace App\Services\Nutrition;

use App\Models\MeasurementUnit;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use DomainException;

final class UnitConverter
{
    public const SCALE = 8;

    public function convert(string|int $amount, MeasurementUnit $from, MeasurementUnit $to): string
    {
        if ($from->dimension !== $to->dimension) {
            throw new DomainException('Units from different dimensions cannot be converted.');
        }

        if (BigDecimal::of((string) $from->factor_to_base)->compareTo('0') <= 0
            || BigDecimal::of((string) $to->factor_to_base)->compareTo('0') <= 0) {
            throw new DomainException('Unit conversion factors must be greater than zero.');
        }

        if ($from->base_unit_code !== $to->base_unit_code) {
            throw new DomainException('Units do not share a common base unit.');
        }

        return (string) BigDecimal::of((string) $amount)
            ->multipliedBy((string) $from->factor_to_base)
            ->dividedBy((string) $to->factor_to_base, self::SCALE, RoundingMode::HalfUp)
            ->toScale(self::SCALE, RoundingMode::HalfUp);
    }
}
