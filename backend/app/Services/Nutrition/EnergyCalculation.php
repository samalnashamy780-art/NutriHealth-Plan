<?php

namespace App\Services\Nutrition;

final readonly class EnergyCalculation
{
    /**
     * @param  array<string, ?string>  $contributions
     * @param  array<string, string>  $kcalPerGramFactors
     */
    public function __construct(
        public array $contributions,
        public string $knownSubtotalKcal,
        public ?string $calculatedEnergyKcal,
        public ?string $differenceFromSourceKcal,
        public array $kcalPerGramFactors,
        public string $algorithmVersion = EnergyContributionCalculator::ALGORITHM_VERSION,
    ) {}
}
