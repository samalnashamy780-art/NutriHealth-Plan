<?php

namespace App\Services\Criteria;

use App\Models\DataRelease;
use App\Models\IndicatorCriterion;
use App\Models\MeasurementUnit;
use App\Models\NutrientCriterion;
use App\Services\Nutrition\UnitConverter;
use Brick\Math\BigDecimal;
use DomainException;
use InvalidArgumentException;

final readonly class CriteriaEvaluator
{
    public function __construct(private UnitConverter $unitConverter) {}

    public function evaluateIndicator(
        IndicatorCriterion $criterion,
        DataRelease $release,
        CriterionContext $context,
        ?IndicatorObservationValue $observation,
        ?MeasurementUnit $criterionUnit,
    ): CriterionEvaluationResult {
        $this->assertApprovedRelease($criterion, $release);

        $applicability = $this->evaluateProfileApplicability($criterion, $context);
        if ($applicability->applicability !== ApplicabilityStatus::Applicable) {
            return $applicability;
        }

        if ($observation === null) {
            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                'unknown',
                'No observation was supplied.',
            );
        }

        if ($observation->healthIndicatorId !== (int) $criterion->health_indicator_id) {
            throw new InvalidArgumentException('The observation does not match the criterion indicator.');
        }

        if ($observation->valueKind !== $criterion->value_kind) {
            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                'unknown',
                'The observation value kind does not match the criterion.',
            );
        }

        if ($criterion->value_kind === 'text') {
            $matches = $observation->textValue === $criterion->expected_text;

            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                $matches ? 'matches' : 'does_not_match',
            );
        }

        if ($criterionUnit === null || (int) $criterion->unit_id !== (int) $criterionUnit->unit_id) {
            throw new InvalidArgumentException('The criterion measurement unit is required and must match its unit_id.');
        }

        try {
            $value = BigDecimal::of($this->unitConverter->convert(
                $observation->numericValue,
                $observation->unit,
                $criterionUnit,
            ));
        } catch (DomainException $exception) {
            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                'unknown',
                $exception->getMessage(),
            );
        }

        if ($criterion->value_min !== null) {
            $comparison = $value->compareTo((string) $criterion->value_min);
            if ($comparison < 0 || ($comparison === 0 && ! $criterion->min_inclusive)) {
                return new CriterionEvaluationResult(ApplicabilityStatus::Applicable, 'outside_bounds');
            }
        }

        if ($criterion->value_max !== null) {
            $comparison = $value->compareTo((string) $criterion->value_max);
            if ($comparison > 0 || ($comparison === 0 && ! $criterion->max_inclusive)) {
                return new CriterionEvaluationResult(ApplicabilityStatus::Applicable, 'outside_bounds');
            }
        }

        return new CriterionEvaluationResult(ApplicabilityStatus::Applicable, 'within_bounds');
    }

    public function evaluateNutrient(
        NutrientCriterion $criterion,
        DataRelease $release,
        CriterionContext $context,
        ?NutrientIntake $intake,
        ?MeasurementUnit $criterionUnit,
    ): CriterionEvaluationResult {
        $this->assertApprovedRelease($criterion, $release);

        $conditionResult = $this->evaluateNutrientConditions($criterion, $context);
        $applicability = $this->combineApplicability(
            $this->evaluateProfileApplicability($criterion, $context),
            $conditionResult,
        );
        if ($applicability->applicability !== ApplicabilityStatus::Applicable) {
            return $applicability;
        }

        if ($intake === null || $intake->amount === null) {
            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                'unknown',
                'The nutrient amount is unavailable or incomplete.',
            );
        }

        if ($intake->nutrientId !== (int) $criterion->nutrient_id) {
            throw new InvalidArgumentException('The intake does not match the criterion nutrient.');
        }

        if ($intake->valueBasis !== $criterion->value_basis) {
            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                'unknown',
                'The intake and criterion use different value bases.',
            );
        }

        if ($criterionUnit === null || (int) $criterion->unit_id !== (int) $criterionUnit->unit_id) {
            throw new InvalidArgumentException('The criterion measurement unit is required and must match its unit_id.');
        }

        try {
            $amount = BigDecimal::of($this->unitConverter->convert(
                $intake->amount,
                $intake->unit,
                $criterionUnit,
            ));
        } catch (DomainException $exception) {
            return new CriterionEvaluationResult(
                ApplicabilityStatus::Applicable,
                'unknown',
                $exception->getMessage(),
            );
        }

        return new CriterionEvaluationResult(
            ApplicabilityStatus::Applicable,
            $this->compareNutrientAmount($criterion, $amount),
        );
    }

    private function assertApprovedRelease(
        NutrientCriterion|IndicatorCriterion $criterion,
        DataRelease $release,
    ): void {
        if ($criterion->review_status !== 'approved'
            || $release->release_status !== 'published'
            || (int) $criterion->data_release_id !== (int) $release->data_release_id) {
            throw new DomainException('Only approved criteria from the matching published release can be evaluated.');
        }
    }

    private function evaluateProfileApplicability(
        NutrientCriterion|IndicatorCriterion $criterion,
        CriterionContext $context,
    ): CriterionEvaluationResult {
        $unknownReasons = [];

        $healthConditionId = $criterion->getAttribute('health_condition_id');
        $diseaseStageId = $criterion->disease_stage_id;
        if ($healthConditionId !== null) {
            if ($context->healthConditionStages === null) {
                $unknownReasons[] = 'Health conditions are unavailable.';
            } elseif (! array_key_exists((int) $healthConditionId, $context->healthConditionStages)) {
                return new CriterionEvaluationResult(ApplicabilityStatus::NotApplicable);
            } elseif ($diseaseStageId !== null) {
                $memberStageId = $context->healthConditionStages[(int) $healthConditionId];
                if ($memberStageId === null) {
                    $unknownReasons[] = 'The member disease stage is unavailable.';
                } elseif ($memberStageId !== (int) $diseaseStageId) {
                    return new CriterionEvaluationResult(ApplicabilityStatus::NotApplicable);
                }
            }
        } elseif ($diseaseStageId !== null) {
            throw new DomainException('A disease-stage criterion must also identify its health condition.');
        }

        if ($criterion->age_min_months !== null || $criterion->age_max_months !== null) {
            if ($context->ageMonths === null) {
                $unknownReasons[] = 'Age is unavailable.';
            } elseif (($criterion->age_min_months !== null && $context->ageMonths < $criterion->age_min_months)
                || ($criterion->age_max_months !== null && $context->ageMonths > $criterion->age_max_months)) {
                return new CriterionEvaluationResult(ApplicabilityStatus::NotApplicable);
            }
        }

        if ($criterion->sex !== null) {
            if ($context->sex === null || $context->sex === 'unspecified') {
                $unknownReasons[] = 'Sex is unavailable.';
            } elseif ($context->sex !== $criterion->sex) {
                return new CriterionEvaluationResult(ApplicabilityStatus::NotApplicable);
            }
        }

        if ($criterion->physiological_state !== null) {
            if ($context->physiologicalState === null) {
                $unknownReasons[] = 'Physiological state is unavailable.';
            } elseif ($context->physiologicalState !== $criterion->physiological_state) {
                return new CriterionEvaluationResult(ApplicabilityStatus::NotApplicable);
            }
        }

        return $unknownReasons === []
            ? new CriterionEvaluationResult(ApplicabilityStatus::Applicable)
            : new CriterionEvaluationResult(
                ApplicabilityStatus::Unknown,
                reason: implode(' ', $unknownReasons),
            );
    }

    private function evaluateNutrientConditions(
        NutrientCriterion $criterion,
        CriterionContext $context,
    ): CriterionEvaluationResult {
        $conditions = $criterion->applicability_conditions;
        if ($conditions === null) {
            return new CriterionEvaluationResult(ApplicabilityStatus::Applicable);
        }

        if (! is_array($conditions) || ! array_is_list($conditions) || $conditions === []) {
            throw new DomainException('Nutrient criteria conditions must be null or a non-empty flat list.');
        }

        $statuses = [];
        $reasons = [];
        foreach ($conditions as $condition) {
            if (! is_array($condition) || ! isset($condition['code'], $condition['operator'])
                || ! is_string($condition['code']) || $condition['code'] === ''
                || ! is_string($condition['operator'])
                || ($condition['attribute'] ?? null) !== 'health_indicator'
                || ! array_key_exists('value', $condition)) {
                throw new DomainException('A nutrient criterion contains a malformed applicability condition.');
            }

            $observation = $context->observationsByCode[$condition['code']] ?? null;
            if ($observation === null) {
                $statuses[] = ApplicabilityStatus::Unknown;
                $reasons[] = "Indicator {$condition['code']} is unavailable.";

                continue;
            }

            [$status, $reason] = $this->compareCondition($condition, $observation, $context);
            $statuses[] = $status;
            if ($reason !== null) {
                $reasons[] = $reason;
            }
        }

        $combined = $this->combineConditions($criterion->conditions_match, $statuses);

        return new CriterionEvaluationResult(
            $combined,
            reason: $reasons === [] ? null : implode(' ', array_unique($reasons)),
        );
    }

    /**
     * @param  array<string, mixed>  $condition
     * @return array{ApplicabilityStatus, ?string}
     */
    private function compareCondition(
        array $condition,
        IndicatorObservationValue $observation,
        CriterionContext $context,
    ): array {
        $operator = $condition['operator'];
        $expected = $condition['value'];

        if ($observation->valueKind === 'text') {
            if (! is_string($expected) || isset($condition['unit_code']) || ! in_array($operator, ['eq', 'neq'], true)) {
                return [ApplicabilityStatus::Unknown, 'The text indicator condition cannot be compared safely.'];
            }

            $matches = $observation->textValue === $expected;
            $satisfied = $operator === 'eq' ? $matches : ! $matches;

            return [
                $satisfied ? ApplicabilityStatus::Applicable : ApplicabilityStatus::NotApplicable,
                null,
            ];
        }

        if (! is_scalar($expected) || ! is_numeric((string) $expected)) {
            return [ApplicabilityStatus::Unknown, 'The numeric indicator condition has a non-numeric target.'];
        }

        $targetUnit = isset($condition['unit_code'])
            ? ($context->unitsByCode[$condition['unit_code']] ?? null)
            : $observation->unit;

        if ($targetUnit === null) {
            return [ApplicabilityStatus::Unknown, 'The condition measurement unit is unavailable.'];
        }

        try {
            $observedValue = BigDecimal::of($this->unitConverter->convert(
                $observation->numericValue,
                $observation->unit,
                $targetUnit,
            ));
        } catch (DomainException $exception) {
            return [ApplicabilityStatus::Unknown, $exception->getMessage()];
        }

        $comparison = $observedValue->compareTo((string) $expected);
        $satisfied = match ($operator) {
            'lt' => $comparison < 0,
            'lte' => $comparison <= 0,
            'gt' => $comparison > 0,
            'gte' => $comparison >= 0,
            'eq' => $comparison === 0,
            'neq' => $comparison !== 0,
            default => null,
        };

        if ($satisfied === null) {
            return [ApplicabilityStatus::Unknown, 'The indicator condition operator is unsupported.'];
        }

        return [
            $satisfied ? ApplicabilityStatus::Applicable : ApplicabilityStatus::NotApplicable,
            null,
        ];
    }

    /**
     * @param  list<ApplicabilityStatus>  $statuses
     */
    private function combineConditions(string $matchMode, array $statuses): ApplicabilityStatus
    {
        if (! in_array($matchMode, ['all', 'any'], true)) {
            throw new DomainException('Nutrient criteria conditions_match must be all or any.');
        }

        if ($matchMode === 'all') {
            if (in_array(ApplicabilityStatus::NotApplicable, $statuses, true)) {
                return ApplicabilityStatus::NotApplicable;
            }

            return in_array(ApplicabilityStatus::Unknown, $statuses, true)
                ? ApplicabilityStatus::Unknown
                : ApplicabilityStatus::Applicable;
        }

        if (in_array(ApplicabilityStatus::Applicable, $statuses, true)) {
            return ApplicabilityStatus::Applicable;
        }

        return in_array(ApplicabilityStatus::Unknown, $statuses, true)
            ? ApplicabilityStatus::Unknown
            : ApplicabilityStatus::NotApplicable;
    }

    private function combineApplicability(
        CriterionEvaluationResult $profileResult,
        CriterionEvaluationResult $conditionResult,
    ): CriterionEvaluationResult {
        if ($profileResult->applicability === ApplicabilityStatus::NotApplicable
            || $conditionResult->applicability === ApplicabilityStatus::NotApplicable) {
            return new CriterionEvaluationResult(ApplicabilityStatus::NotApplicable);
        }

        if ($profileResult->applicability === ApplicabilityStatus::Unknown
            || $conditionResult->applicability === ApplicabilityStatus::Unknown) {
            $reasons = array_filter([$profileResult->reason, $conditionResult->reason]);

            return new CriterionEvaluationResult(
                ApplicabilityStatus::Unknown,
                reason: $reasons === [] ? null : implode(' ', array_unique($reasons)),
            );
        }

        return new CriterionEvaluationResult(ApplicabilityStatus::Applicable);
    }

    private function compareNutrientAmount(NutrientCriterion $criterion, BigDecimal $amount): string
    {
        if ($criterion->upper_limit_value !== null) {
            return $amount->compareTo((string) $criterion->upper_limit_value) > 0
                ? 'above_upper_limit'
                : 'at_or_below_upper_limit';
        }

        if ($criterion->intake_reference_type === 'amdr') {
            if ($criterion->value_min === null || $criterion->value_max === null) {
                return 'unknown';
            }

            if ($amount->compareTo((string) $criterion->value_min) < 0) {
                return 'below_range';
            }

            return $amount->compareTo((string) $criterion->value_max) > 0
                ? 'above_range'
                : 'within_range';
        }

        if ($criterion->intake_reference_type === 'guideline_limit') {
            $limit = $criterion->value_max ?? $criterion->target_value;

            return $limit === null
                ? 'unknown'
                : ($amount->compareTo((string) $limit) > 0 ? 'above_limit' : 'at_or_below_limit');
        }

        if (in_array($criterion->intake_reference_type, ['ear', 'rda', 'ai', 'guideline_target'], true)) {
            if ($criterion->target_value === null) {
                return 'unknown';
            }

            return $amount->compareTo((string) $criterion->target_value) < 0
                ? 'below_target'
                : 'at_or_above_target';
        }

        if ($criterion->value_min !== null && $criterion->value_max !== null) {
            if ($amount->compareTo((string) $criterion->value_min) < 0) {
                return 'below_range';
            }

            return $amount->compareTo((string) $criterion->value_max) > 0
                ? 'above_range'
                : 'within_range';
        }

        if ($criterion->target_value !== null) {
            return $amount->compareTo((string) $criterion->target_value) < 0
                ? 'below_target'
                : 'at_or_above_target';
        }

        return 'unknown';
    }
}
