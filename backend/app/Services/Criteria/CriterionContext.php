<?php

namespace App\Services\Criteria;

use App\Models\MeasurementUnit;
use InvalidArgumentException;

final readonly class CriterionContext
{
    /**
     * @param  array<string, IndicatorObservationValue>  $observationsByCode
     * @param  array<string, MeasurementUnit>  $unitsByCode
     * @param  array<int, ?int>|null  $healthConditionStages
     */
    public function __construct(
        public ?int $ageMonths,
        public ?string $sex,
        public ?string $physiologicalState,
        public array $observationsByCode = [],
        public array $unitsByCode = [],
        public ?array $healthConditionStages = null,
    ) {
        if ($ageMonths !== null && $ageMonths < 0) {
            throw new InvalidArgumentException('Age in months cannot be negative.');
        }

        foreach ($observationsByCode as $code => $observation) {
            if (! is_string($code) || ! $observation instanceof IndicatorObservationValue
                || $observation->indicatorCode !== $code) {
                throw new InvalidArgumentException('Indicator observations must be keyed by their indicator code.');
            }
        }

        foreach ($unitsByCode as $code => $unit) {
            if (! is_string($code) || ! $unit instanceof MeasurementUnit || $unit->unit_code !== $code) {
                throw new InvalidArgumentException('Measurement units must be keyed by their unit code.');
            }
        }

        if ($healthConditionStages !== null) {
            foreach ($healthConditionStages as $conditionId => $stageId) {
                if (! is_int($conditionId) || $conditionId <= 0
                    || ($stageId !== null && (! is_int($stageId) || $stageId <= 0))) {
                    throw new InvalidArgumentException('Health condition and stage identifiers must be positive.');
                }
            }
        }
    }
}
