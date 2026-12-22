<?php

namespace App\Services\Nutrition;

use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use InvalidArgumentException;

final class EnergyContributionCalculator
{
    public const ALGORITHM_VERSION = 'macro-energy-v1';

    /**
     * @param  array<string, ?string>  $macronutrientGrams
     * @param  array<string, string>  $kcalPerGramFactors
     */
    public function calculate(
        array $macronutrientGrams,
        array $kcalPerGramFactors,
        ?string $sourceEnergyKcal,
    ): EnergyCalculation {
        if ($macronutrientGrams === []
            || array_diff_key($macronutrientGrams, $kcalPerGramFactors) !== []
            || array_diff_key($kcalPerGramFactors, $macronutrientGrams) !== []) {
            throw new InvalidArgumentException('Each macronutrient must have an explicit energy factor.');
        }

        $knownSubtotal = BigDecimal::zero();
        $contributions = [];
        $complete = true;

        foreach ($macronutrientGrams as $code => $grams) {
            if ($code === '') {
                throw new InvalidArgumentException('Macronutrient codes cannot be empty.');
            }

            $factor = BigDecimal::of($kcalPerGramFactors[$code]);
            if ($factor->compareTo('0') <= 0) {
                throw new InvalidArgumentException('Energy factors must be greater than zero.');
            }

            if ($grams === null) {
                $contributions[$code] = null;
                $complete = false;

                continue;
            }

            $gramsValue = BigDecimal::of($grams);
            if ($gramsValue->compareTo('0') < 0) {
                throw new InvalidArgumentException('Macronutrient amounts cannot be negative.');
            }

            $contribution = $gramsValue->multipliedBy($factor)
                ->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);
            $contributions[$code] = (string) $contribution;
            $knownSubtotal = $knownSubtotal->plus($contribution);
        }

        $knownSubtotal = $knownSubtotal->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);
        $calculatedEnergy = $complete ? (string) $knownSubtotal : null;
        $difference = null;
        $sourceEnergy = $sourceEnergyKcal === null ? null : BigDecimal::of($sourceEnergyKcal);

        if ($sourceEnergy !== null && $sourceEnergy->compareTo('0') < 0) {
            throw new InvalidArgumentException('Source energy cannot be negative.');
        }

        if ($calculatedEnergy !== null && $sourceEnergy !== null) {
            $difference = (string) $knownSubtotal
                ->minus($sourceEnergy)
                ->toScale(UnitConverter::SCALE, RoundingMode::HalfUp);
        }

        return new EnergyCalculation(
            contributions: $contributions,
            knownSubtotalKcal: (string) $knownSubtotal,
            calculatedEnergyKcal: $calculatedEnergy,
            differenceFromSourceKcal: $difference,
            kcalPerGramFactors: $kcalPerGramFactors,
        );
    }
}
