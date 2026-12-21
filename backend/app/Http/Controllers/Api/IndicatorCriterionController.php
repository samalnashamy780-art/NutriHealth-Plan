<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\IndicatorCriterionResource;
use App\Models\DataRelease;
use App\Models\IndicatorCriterion;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class IndicatorCriterionController extends CriterionControllerSupport
{
    private const RELATIONS = [
        'diseaseStage.healthCondition',
        'healthIndicator',
        'unit',
        'dataRelease.dataSource',
    ];

    private const PURPOSES = [
        'diagnosis', 'staging', 'monitoring', 'target_range', 'recommendation_modifier',
    ];

    private const EVIDENCE_GRADES = [
        'high', 'moderate', 'low', 'very_low', 'expert_consensus',
    ];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'data_release_id' => ['nullable', 'integer', 'exists:data_releases,data_release_id'],
            'review_status' => ['nullable', Rule::in(['draft', 'in_review', 'approved', 'rejected'])],
            'health_condition_id' => ['nullable', 'integer', 'exists:health_conditions,health_condition_id'],
            'health_indicator_id' => ['nullable', 'integer', 'exists:health_indicators,health_indicator_id'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $criteria = IndicatorCriterion::query()
            ->with(self::RELATIONS)
            ->when(isset($validated['data_release_id']), fn ($query) => $query->where(
                'data_release_id',
                $validated['data_release_id'],
            ))
            ->when(isset($validated['review_status']), fn ($query) => $query->where(
                'review_status',
                $validated['review_status'],
            ))
            ->when(isset($validated['health_condition_id']), fn ($query) => $query->whereHas(
                'diseaseStage',
                fn ($stageQuery) => $stageQuery->where(
                    'health_condition_id',
                    $validated['health_condition_id'],
                ),
            ))
            ->when(isset($validated['health_indicator_id']), fn ($query) => $query->where(
                'health_indicator_id',
                $validated['health_indicator_id'],
            ))
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('criterion_code', 'like', "%{$search}%")
                        ->orWhereHas('healthIndicator', function ($query) use ($search): void {
                            $query->where('indicator_code', 'like', "%{$search}%")
                                ->orWhere('name_ar', 'like', "%{$search}%")
                                ->orWhere('name_en', 'like', "%{$search}%");
                        })
                        ->orWhereHas('diseaseStage', function ($query) use ($search): void {
                            $query->whereHas('healthCondition', function ($conditionQuery) use ($search): void {
                                $conditionQuery->where('condition_code', 'like', "%{$search}%")
                                    ->orWhere('name_ar', 'like', "%{$search}%")
                                    ->orWhere('name_en', 'like', "%{$search}%");
                            });
                        });
                });
            })
            ->orderBy('criterion_code')
            ->orderBy('indicator_criterion_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => IndicatorCriterionResource::collection($criteria->items())->resolve($request),
            'meta' => [
                'current_page' => $criteria->currentPage(),
                'per_page' => $criteria->perPage(),
                'total' => $criteria->total(),
                'last_page' => $criteria->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $indicator_criterion_id): JsonResponse
    {
        $criterion = IndicatorCriterion::query()
            ->with(self::RELATIONS)
            ->findOrFail($indicator_criterion_id);

        return response()->json([
            'data' => (new IndicatorCriterionResource($criterion))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $releaseId = $request->validate([
            'data_release_id' => ['required', 'integer', 'exists:data_releases,data_release_id'],
        ])['data_release_id'];

        $criterion = DB::transaction(function () use ($request, $releaseId): IndicatorCriterion {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($releaseId);
            $this->ensureDraft($release, 'Indicator criteria');
            $validated = $request->validate($this->rules($releaseId));
            $this->validateShape($validated);

            $validated['data_release_id'] = $release->data_release_id;
            $criterion = IndicatorCriterion::query()->create($validated);
            $criterion->refresh()->load(self::RELATIONS);
            $this->recordChange(
                $request,
                $release,
                'indicator_criteria',
                $criterion,
                'create',
                null,
                $this->snapshot($criterion),
            );

            return $criterion;
        });

        return response()->json([
            'data' => (new IndicatorCriterionResource($criterion))->resolve($request),
        ], 201);
    }

    public function update(
        Request $request,
        int $indicator_criterion_id,
    ): JsonResponse {
        $criterion = DB::transaction(function () use (
            $request,
            $indicator_criterion_id,
        ): IndicatorCriterion {
            $criterion = IndicatorCriterion::query()
                ->lockForUpdate()
                ->findOrFail($indicator_criterion_id);
            $release = DataRelease::query()
                ->lockForUpdate()
                ->findOrFail($criterion->data_release_id);
            $this->ensureDraft($release, 'Indicator criteria');
            $validated = $request->validate($this->rules(
                $release->data_release_id,
                $criterion,
            ));

            if ($validated === []) {
                throw ValidationException::withMessages([
                    'criterion_code' => ['Provide at least one criterion field to update.'],
                ]);
            }

            $this->validateShape($validated, $criterion);
            $oldData = $this->snapshot($criterion);
            $criterion->update($validated);
            $criterion->load(self::RELATIONS);
            $newData = $this->snapshot($criterion);
            if ($oldData !== $newData) {
                $this->recordChange(
                    $request,
                    $release,
                    'indicator_criteria',
                    $criterion,
                    'update',
                    $oldData,
                    $newData,
                );
            }

            return $criterion;
        });

        return response()->json([
            'data' => (new IndicatorCriterionResource($criterion))->resolve($request),
        ]);
    }

    private function rules(
        int $releaseId,
        ?IndicatorCriterion $criterion = null,
    ): array {
        $indicatorRule = Rule::exists('health_indicators', 'health_indicator_id')
            ->where(function (Builder $query) use ($criterion): void {
                $query->where(function (Builder $query) use ($criterion): void {
                    $query->where('is_active', true);
                    if ($criterion !== null) {
                        $query->orWhere(
                            'health_indicator_id',
                            $criterion->health_indicator_id,
                        );
                    }
                });
            });
        $codeRule = Rule::unique('indicator_criteria', 'criterion_code')
            ->where(fn (Builder $query) => $query->where('data_release_id', $releaseId));
        if ($criterion !== null) {
            $codeRule->ignore(
                $criterion->indicator_criterion_id,
                'indicator_criterion_id',
            );
        }

        return [
            'data_release_id' => [$criterion === null ? 'required' : 'prohibited', 'integer'],
            'health_condition_id' => ['prohibited'],
            'criterion_code' => [
                $criterion === null ? 'required' : 'sometimes',
                'string',
                'max:100',
                'regex:/^[A-Z0-9][A-Z0-9_-]*$/',
                $codeRule,
            ],
            'disease_stage_id' => [
                'sometimes',
                'nullable',
                'integer',
                'exists:disease_stages,disease_stage_id',
            ],
            'health_indicator_id' => [
                $criterion === null ? 'required' : 'sometimes',
                'integer',
                $indicatorRule,
            ],
            'value_kind' => [
                $criterion === null ? 'required' : 'sometimes',
                Rule::in(['numeric', 'text']),
            ],
            'indicator_purpose' => [
                $criterion === null ? 'required' : 'sometimes',
                Rule::in(self::PURPOSES),
            ],
            'value_min' => ['sometimes', 'nullable', 'numeric', 'min:-999999999999.999999', 'max:999999999999.999999'],
            'min_inclusive' => ['sometimes', 'boolean'],
            'value_max' => ['sometimes', 'nullable', 'numeric', 'min:-999999999999.999999', 'max:999999999999.999999'],
            'max_inclusive' => ['sometimes', 'boolean'],
            'expected_text' => ['sometimes', 'nullable', 'string', 'max:180'],
            'unit_id' => ['sometimes', 'nullable', 'integer', 'exists:measurement_units,unit_id'],
            'age_min_months' => ['sometimes', 'nullable', 'integer', 'min:0'],
            'age_max_months' => ['sometimes', 'nullable', 'integer', 'min:0'],
            'sex' => ['sometimes', 'nullable', Rule::in(['female', 'male'])],
            'physiological_state' => ['sometimes', 'nullable', Rule::in(['pregnancy', 'lactation'])],
            'exceptions_and_cautions' => ['sometimes', 'nullable', 'string', 'max:16000'],
            'rationale' => ['sometimes', 'nullable', 'string', 'max:16000'],
            'source_location' => ['sometimes', 'nullable', 'string', 'max:150'],
            'evidence_grade' => ['sometimes', 'nullable', Rule::in(self::EVIDENCE_GRADES)],
            'review_status' => ['prohibited'],
        ];
    }

    private function validateShape(
        array $validated,
        ?IndicatorCriterion $criterion = null,
    ): void {
        $value = fn (string $key) => array_key_exists($key, $validated)
            ? $validated[$key]
            : $criterion?->getAttribute($key);
        $indicatorId = $value('health_indicator_id');
        $valueKind = $value('value_kind');
        $purpose = $value('indicator_purpose');
        $minimum = $value('value_min');
        $maximum = $value('value_max');
        $expectedText = $value('expected_text');
        $unitId = $value('unit_id');

        $indicator = DB::table('health_indicators')
            ->where('health_indicator_id', $indicatorId)
            ->first(['value_kind']);
        if ($indicator === null || $indicator->value_kind !== $valueKind) {
            throw ValidationException::withMessages([
                'value_kind' => ['The criterion value kind must match its health indicator.'],
            ]);
        }
        if ($purpose === 'staging' && $value('disease_stage_id') === null) {
            throw ValidationException::withMessages([
                'disease_stage_id' => ['Staging criteria require a disease stage.'],
            ]);
        }

        if ($valueKind === 'numeric') {
            if ($expectedText !== null || $unitId === null
                || ($minimum === null && $maximum === null)) {
                throw ValidationException::withMessages([
                    'value_min' => [
                        'Numeric criteria require a unit and at least one numeric boundary, with no expected text.',
                    ],
                ]);
            }
            $minInclusive = $value('min_inclusive') ?? true;
            $maxInclusive = $value('max_inclusive') ?? true;
            if ($minimum !== null && $maximum !== null
                && ((float) $minimum > (float) $maximum
                    || ((float) $minimum === (float) $maximum
                        && (! $minInclusive || ! $maxInclusive)))) {
                throw ValidationException::withMessages([
                    'value_max' => ['Numeric criterion bounds must form a non-empty range.'],
                ]);
            }
            if (($minimum === null && ! $minInclusive)
                || ($maximum === null && ! $maxInclusive)) {
                throw ValidationException::withMessages([
                    'min_inclusive' => ['An absent boundary must be inclusive.'],
                ]);
            }
        } elseif ($expectedText === null || $expectedText === ''
            || $minimum !== null || $maximum !== null || $unitId !== null) {
            throw ValidationException::withMessages([
                'expected_text' => [
                    'Text criteria require expected text and cannot contain numeric bounds or a unit.',
                ],
            ]);
        }

        if ($value('age_min_months') !== null && $value('age_max_months') !== null
            && (int) $value('age_min_months') > (int) $value('age_max_months')) {
            throw ValidationException::withMessages([
                'age_max_months' => ['The maximum age must not be less than the minimum age.'],
            ]);
        }
        if ($value('physiological_state') !== null && $value('sex') === 'male') {
            throw ValidationException::withMessages([
                'sex' => ['Pregnancy or lactation criteria must not be assigned to males.'],
            ]);
        }
    }

    private function snapshot(IndicatorCriterion $criterion): array
    {
        return [
            'indicator_criterion_id' => $criterion->indicator_criterion_id,
            'data_release_id' => $criterion->data_release_id,
            'criterion_code' => $criterion->criterion_code,
            'disease_stage_id' => $criterion->disease_stage_id,
            'health_indicator_id' => $criterion->health_indicator_id,
            'value_kind' => $criterion->value_kind,
            'indicator_purpose' => $criterion->indicator_purpose,
            'value_min' => $criterion->value_min,
            'min_inclusive' => $criterion->min_inclusive,
            'value_max' => $criterion->value_max,
            'max_inclusive' => $criterion->max_inclusive,
            'expected_text' => $criterion->expected_text,
            'unit_id' => $criterion->unit_id,
            'age_min_months' => $criterion->age_min_months,
            'age_max_months' => $criterion->age_max_months,
            'sex' => $criterion->sex,
            'physiological_state' => $criterion->physiological_state,
            'exceptions_and_cautions' => $criterion->exceptions_and_cautions,
            'rationale' => $criterion->rationale,
            'source_location' => $criterion->source_location,
            'evidence_grade' => $criterion->evidence_grade,
            'review_status' => $criterion->review_status,
        ];
    }
}
