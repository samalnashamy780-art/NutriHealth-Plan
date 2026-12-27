<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DataRelease;
use App\Models\IndicatorCriterion;
use App\Models\MeasurementUnit;
use App\Models\NutrientCriterion;
use App\Services\Criteria\ApplicabilityStatus;
use App\Services\Criteria\CriteriaEvaluator;
use App\Services\Criteria\CriterionContext;
use App\Services\Criteria\CriterionEvaluationResult;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class CriteriaTestBenchController extends Controller
{
    public function evaluate(Request $request, CriteriaEvaluator $evaluator): JsonResponse
    {
        $validated = $request->validate([
            'age_months' => ['nullable', 'integer', 'min:0', 'max:1500'],
            'sex' => ['nullable', 'string', Rule::in(['male', 'female'])],
            'physiological_state' => ['nullable', 'string', Rule::in(['pregnancy', 'lactation'])],
            'health_condition_ids' => ['nullable', 'array'],
            'health_condition_ids.*' => ['integer', 'min:1'],
        ]);

        $conditionStages = null;
        if (array_key_exists('health_condition_ids', $validated) && is_array($validated['health_condition_ids'])) {
            $conditionStages = [];
            foreach ($validated['health_condition_ids'] as $id) {
                $conditionStages[(int) $id] = null;
            }
        }

        $unitsByCode = MeasurementUnit::query()->get()->keyBy('unit_code')->all();
        $unitsById = MeasurementUnit::query()->get()->keyBy('unit_id')->all();

        $context = new CriterionContext(
            ageMonths: isset($validated['age_months']) ? (int) $validated['age_months'] : null,
            sex: $validated['sex'] ?? null,
            physiologicalState: $validated['physiological_state'] ?? null,
            observationsByCode: [],
            unitsByCode: $unitsByCode,
            healthConditionStages: $conditionStages,
        );

        $publishedReleases = DataRelease::query()
            ->where('release_status', 'published')
            ->get()
            ->keyBy('data_release_id');

        $results = [];
        $summary = [
            'applicable' => 0,
            'not_applicable' => 0,
            'unknown' => 0,
        ];

        $nutrientCriteria = NutrientCriterion::query()
            ->where('review_status', 'approved')
            ->whereIn('data_release_id', $publishedReleases->keys())
            ->orderBy('criterion_code')
            ->get();

        foreach ($nutrientCriteria as $criterion) {
            $release = $publishedReleases->get($criterion->data_release_id);
            $unit = $criterion->unit_id === null ? null : ($unitsById[$criterion->unit_id] ?? null);
            $eval = $evaluator->evaluateNutrient($criterion, $release, $context, null, $unit);
            $this->appendResult($results, $summary, 'nutrient', $criterion->criterion_code, $release->version_label, $eval);
        }

        $indicatorCriteria = IndicatorCriterion::query()
            ->where('review_status', 'approved')
            ->whereIn('data_release_id', $publishedReleases->keys())
            ->orderBy('criterion_code')
            ->get();

        foreach ($indicatorCriteria as $criterion) {
            $release = $publishedReleases->get($criterion->data_release_id);
            $unit = $criterion->unit_id === null ? null : ($unitsById[$criterion->unit_id] ?? null);
            $eval = $evaluator->evaluateIndicator($criterion, $release, $context, null, $unit);
            $this->appendResult($results, $summary, 'indicator', $criterion->criterion_code, $release->version_label, $eval);
        }

        return response()->json([
            'data' => [
                'algorithm_version' => CriterionEvaluationResult::ALGORITHM_VERSION,
                'summary' => $summary,
                'results' => $results,
            ],
        ]);
    }

    /**
     * @param  array<int, array<string, mixed>>  $results
     * @param  array{applicable: int, not_applicable: int, unknown: int}  $summary
     */
    private function appendResult(
        array &$results,
        array &$summary,
        string $kind,
        string $criterionCode,
        string $releaseVersion,
        CriterionEvaluationResult $eval,
    ): void {
        match ($eval->applicability) {
            ApplicabilityStatus::Applicable => $summary['applicable']++,
            ApplicabilityStatus::NotApplicable => $summary['not_applicable']++,
            ApplicabilityStatus::Unknown => $summary['unknown']++,
        };

        $results[] = [
            'kind' => $kind,
            'criterion_code' => $criterionCode,
            'release_version' => $releaseVersion,
            'applicability' => $eval->applicability->value,
            'finding' => $eval->finding,
            'reason' => $eval->reason,
        ];
    }
}
