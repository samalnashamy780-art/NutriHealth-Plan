<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\NutrientCriterionResource;
use App\Models\DataRelease;
use App\Models\NutrientCriterion;
use App\Rules\ApplicabilityConditionsShape;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class NutrientCriterionController extends CriterionControllerSupport
{
    private const RELATIONS = [
        'nutrient',
        'diseaseStage.healthCondition',
        'unit',
        'dataRelease.dataSource',
    ];

    private const REFERENCE_TYPES = [
        'ear', 'rda', 'ai', 'ul', 'amdr', 'guideline_target', 'guideline_limit', 'other',
    ];

    private const RELATIONSHIP_TYPES = [
        'increase_or_ensure_adequacy',
        'limit_or_reduce',
        'modify_type_source_or_distribution',
        'monitor',
        'no_specific_recommendation',
        'insufficient_or_conflicting_evidence',
    ];

    private const VALUE_BASES = [
        'per_day',
        'per_week',
        'per_kg_body_weight_per_day',
        'percent_of_total_energy',
        'per_1000_kcal',
        'per_meal',
        'per_test',
        'other',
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
            'nutrient_id' => ['nullable', 'integer', 'exists:nutrients,nutrient_id'],
            'health_condition_id' => ['nullable', 'integer', 'exists:health_conditions,health_condition_id'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $criteria = NutrientCriterion::query()
            ->with(self::RELATIONS)
            ->when(isset($validated['data_release_id']), fn ($query) => $query->where(
                'data_release_id',
                $validated['data_release_id'],
            ))
            ->when(isset($validated['review_status']), fn ($query) => $query->where(
                'review_status',
                $validated['review_status'],
            ))
            ->when(isset($validated['nutrient_id']), fn ($query) => $query->where(
                'nutrient_id',
                $validated['nutrient_id'],
            ))
            ->when(isset($validated['health_condition_id']), fn ($query) => $query->whereHas(
                'diseaseStage',
                fn ($stageQuery) => $stageQuery->where(
                    'health_condition_id',
                    $validated['health_condition_id'],
                ),
            ))
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('criterion_code', 'like', "%{$search}%")
                        ->orWhereHas('nutrient', function ($query) use ($search): void {
                            $query->where('nutrient_code', 'like', "%{$search}%")
                                ->orWhere('name_ar', 'like', "%{$search}%")
                                ->orWhere('name_en', 'like', "%{$search}%");
                        });
                });
            })
            ->orderBy('criterion_code')
            ->orderBy('nutrient_criterion_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => NutrientCriterionResource::collection($criteria->items())->resolve($request),
            'meta' => [
                'current_page' => $criteria->currentPage(),
                'per_page' => $criteria->perPage(),
                'total' => $criteria->total(),
                'last_page' => $criteria->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $nutrient_criterion_id): JsonResponse
    {
        $criterion = NutrientCriterion::query()
            ->with(self::RELATIONS)
            ->findOrFail($nutrient_criterion_id);

        return response()->json([
            'data' => (new NutrientCriterionResource($criterion))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $releaseId = $request->validate([
            'data_release_id' => ['required', 'integer', 'exists:data_releases,data_release_id'],
        ])['data_release_id'];

        $criterion = DB::transaction(function () use ($request, $releaseId): NutrientCriterion {
            $release = DataRelease::query()->lockForUpdate()->findOrFail($releaseId);
            $this->ensureDraft($release, 'Nutrient criteria');
            $validated = $request->validate($this->rules($releaseId));
            $this->validateShape($validated);
            $this->assertApplicabilityReferencesExist(
                $validated['applicability_conditions'] ?? null,
            );

            $validated['data_release_id'] = $release->data_release_id;
            $criterion = NutrientCriterion::query()->create($validated);
            $criterion->refresh()->load(self::RELATIONS);
            $this->recordChange(
                $request,
                $release,
                'nutrient_criteria',
                $criterion,
                'create',
                null,
                $this->snapshot($criterion),
            );

            return $criterion;
        });

        return response()->json([
            'data' => (new NutrientCriterionResource($criterion))->resolve($request),
        ], 201);
    }

    public function update(
        Request $request,
        int $nutrient_criterion_id,
    ): JsonResponse {
        $criterion = DB::transaction(function () use (
            $request,
            $nutrient_criterion_id,
        ): NutrientCriterion {
            $criterion = NutrientCriterion::query()
                ->lockForUpdate()
                ->findOrFail($nutrient_criterion_id);
            $release = DataRelease::query()
                ->lockForUpdate()
                ->findOrFail($criterion->data_release_id);
            $this->ensureDraft($release, 'Nutrient criteria');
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
            $conditions = array_key_exists('applicability_conditions', $validated)
                ? $validated['applicability_conditions']
                : $criterion->applicability_conditions;
            $this->assertApplicabilityReferencesExist($conditions);

            $oldData = $this->snapshot($criterion);
            $criterion->update($validated);
            $criterion->load(self::RELATIONS);
            $newData = $this->snapshot($criterion);
            if ($oldData !== $newData) {
                $this->recordChange(
                    $request,
                    $release,
                    'nutrient_criteria',
                    $criterion,
                    'update',
                    $oldData,
                    $newData,
                );
            }

            return $criterion;
        });

        return response()->json([
            'data' => (new NutrientCriterionResource($criterion))->resolve($request),
        ]);
    }

    private function rules(
        int $releaseId,
        ?NutrientCriterion $criterion = null,
    ): array {
        $nutrientRule = Rule::exists('nutrients', 'nutrient_id')
            ->where(function (Builder $query) use ($criterion): void {
                $query->where(function (Builder $query) use ($criterion): void {
                    $query->where('is_active', true);
                    if ($criterion !== null) {
                        $query->orWhere('nutrient_id', $criterion->nutrient_id);
                    }
                });
            });
        $codeRule = Rule::unique('nutrient_criteria', 'criterion_code')
            ->where(fn (Builder $query) => $query->where('data_release_id', $releaseId));
        if ($criterion !== null) {
            $codeRule->ignore(
                $criterion->nutrient_criterion_id,
                'nutrient_criterion_id',
            );
        }

        return [
            'data_release_id' => [$criterion === null ? 'required' : 'prohibited', 'integer'],
            'criterion_code' => [
                $criterion === null ? 'required' : 'sometimes',
                'string',
                'max:100',
                'regex:/^[A-Z0-9][A-Z0-9_-]*$/',
                $codeRule,
            ],
            'nutrient_id' => [
                $criterion === null ? 'required' : 'sometimes',
                'integer',
                $nutrientRule,
            ],
            'health_condition_id' => ['prohibited'],
            'disease_stage_id' => [
                'sometimes',
                'nullable',
                'integer',
                'exists:disease_stages,disease_stage_id',
            ],
            'intake_reference_type' => ['sometimes', 'nullable', Rule::in(self::REFERENCE_TYPES)],
            'relationship_type' => ['sometimes', 'nullable', Rule::in(self::RELATIONSHIP_TYPES)],
            'recommendation_text' => ['sometimes', 'nullable', 'string', 'max:16000'],
            'value_min' => ['sometimes', 'nullable', 'numeric', 'min:0', 'max:999999999999.999999'],
            'target_value' => ['sometimes', 'nullable', 'numeric', 'min:0', 'max:999999999999.999999'],
            'value_max' => ['sometimes', 'nullable', 'numeric', 'min:0', 'max:999999999999.999999'],
            'upper_limit_value' => ['sometimes', 'nullable', 'numeric', 'min:0', 'max:999999999999.999999'],
            'unit_id' => ['sometimes', 'nullable', 'integer', 'exists:measurement_units,unit_id'],
            'value_basis' => ['sometimes', 'nullable', Rule::in(self::VALUE_BASES)],
            'age_min_months' => ['sometimes', 'nullable', 'integer', 'min:0'],
            'age_max_months' => ['sometimes', 'nullable', 'integer', 'min:0'],
            'sex' => ['sometimes', 'nullable', Rule::in(['female', 'male'])],
            'physiological_state' => ['sometimes', 'nullable', Rule::in(['pregnancy', 'lactation'])],
            'conditions_match' => ['sometimes', Rule::in(['all', 'any'])],
            'applicability_conditions' => [
                'sometimes',
                'nullable',
                new ApplicabilityConditionsShape,
            ],
            'exceptions_and_cautions' => ['sometimes', 'nullable', 'string', 'max:16000'],
            'rationale' => ['sometimes', 'nullable', 'string', 'max:16000'],
            'source_location' => ['sometimes', 'nullable', 'string', 'max:150'],
            'evidence_grade' => ['sometimes', 'nullable', Rule::in(self::EVIDENCE_GRADES)],
            'review_status' => ['prohibited'],
        ];
    }

    private function validateShape(
        array $validated,
        ?NutrientCriterion $criterion = null,
    ): void {
        $value = fn (string $key) => array_key_exists($key, $validated)
            ? $validated[$key]
            : $criterion?->getAttribute($key);
        $referenceType = $value('intake_reference_type');
        $relationshipType = $value('relationship_type');
        $minimum = $value('value_min');
        $target = $value('target_value');
        $maximum = $value('value_max');
        $upperLimit = $value('upper_limit_value');
        $hasNumericValue = $minimum !== null || $target !== null
            || $maximum !== null || $upperLimit !== null;

        if ($relationshipType === null
            && ($referenceType === null || ! $hasNumericValue)) {
            throw ValidationException::withMessages([
                'target_value' => [
                    'General criteria require an intake reference type and at least one numeric value.',
                ],
            ]);
        }
        if (! in_array($relationshipType, [
            'no_specific_recommendation',
            'insufficient_or_conflicting_evidence',
            null,
        ], true)
            && $relationshipType !== null
            && $value('recommendation_text') === null
            && ! $hasNumericValue) {
            throw ValidationException::withMessages([
                'recommendation_text' => [
                    'Guidance criteria require recommendation text or a numeric value.',
                ],
            ]);
        }

        if (in_array($referenceType, ['ear', 'rda', 'ai'], true) && $target === null) {
            throw ValidationException::withMessages([
                'target_value' => ["The {$referenceType} reference type requires a target value."],
            ]);
        }
        if ($referenceType === 'amdr' && ($minimum === null || $maximum === null)) {
            throw ValidationException::withMessages([
                'value_min' => ['The amdr reference type requires minimum and maximum values.'],
            ]);
        }
        if ($referenceType === 'ul'
            && ($upperLimit === null || $minimum !== null || $target !== null || $maximum !== null)) {
            throw ValidationException::withMessages([
                'upper_limit_value' => [
                    'The ul reference type requires only an upper-limit value.',
                ],
            ]);
        }
        if ($upperLimit !== null && $referenceType !== 'ul') {
            throw ValidationException::withMessages([
                'upper_limit_value' => ['An upper-limit value is only valid for ul criteria.'],
            ]);
        }
        if ($hasNumericValue && ($value('unit_id') === null || $value('value_basis') === null)) {
            throw ValidationException::withMessages([
                'unit_id' => ['Numeric criterion values require a unit and value basis.'],
            ]);
        }
        if (($minimum !== null && $target !== null && (float) $minimum > (float) $target)
            || ($target !== null && $maximum !== null && (float) $target > (float) $maximum)
            || ($minimum !== null && $maximum !== null && (float) $minimum > (float) $maximum)) {
            throw ValidationException::withMessages([
                'value_min' => ['Nutrient criterion values must be ordered from minimum to maximum.'],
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

    private function assertApplicabilityReferencesExist(mixed $conditions): void
    {
        if (is_string($conditions)) {
            $conditions = json_decode($conditions, true, 512, JSON_THROW_ON_ERROR);
        }
        if (! is_array($conditions)) {
            return;
        }

        foreach ($conditions as $index => $condition) {
            if (! is_array($condition)) {
                continue;
            }
            if (! DB::table('health_indicators')
                ->where('indicator_code', $condition['code'] ?? null)
                ->exists()) {
                throw ValidationException::withMessages([
                    "applicability_conditions.{$index}.code" => [
                        'The condition must reference an existing health indicator code.',
                    ],
                ]);
            }
            if (isset($condition['unit_code']) && ! DB::table('measurement_units')
                ->where('unit_code', $condition['unit_code'])
                ->exists()) {
                throw ValidationException::withMessages([
                    "applicability_conditions.{$index}.unit_code" => [
                        'The condition must reference an existing measurement unit code.',
                    ],
                ]);
            }
        }
    }

    private function snapshot(NutrientCriterion $criterion): array
    {
        return [
            'nutrient_criterion_id' => $criterion->nutrient_criterion_id,
            'data_release_id' => $criterion->data_release_id,
            'criterion_code' => $criterion->criterion_code,
            'nutrient_id' => $criterion->nutrient_id,
            'disease_stage_id' => $criterion->disease_stage_id,
            'intake_reference_type' => $criterion->intake_reference_type,
            'relationship_type' => $criterion->relationship_type,
            'recommendation_text' => $criterion->recommendation_text,
            'value_min' => $criterion->value_min,
            'target_value' => $criterion->target_value,
            'value_max' => $criterion->value_max,
            'upper_limit_value' => $criterion->upper_limit_value,
            'unit_id' => $criterion->unit_id,
            'value_basis' => $criterion->value_basis,
            'age_min_months' => $criterion->age_min_months,
            'age_max_months' => $criterion->age_max_months,
            'sex' => $criterion->sex,
            'physiological_state' => $criterion->physiological_state,
            'conditions_match' => $criterion->conditions_match,
            'applicability_conditions' => $criterion->applicability_conditions,
            'exceptions_and_cautions' => $criterion->exceptions_and_cautions,
            'rationale' => $criterion->rationale,
            'source_location' => $criterion->source_location,
            'evidence_grade' => $criterion->evidence_grade,
            'review_status' => $criterion->review_status,
        ];
    }
}
