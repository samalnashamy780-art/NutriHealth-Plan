<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\HealthIndicatorResource;
use App\Models\HealthIndicator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class HealthIndicatorController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'indicator_type' => ['nullable', 'string', Rule::in(['laboratory', 'vital_sign', 'anthropometric', 'other'])],
            'value_kind' => ['nullable', 'string', Rule::in(['numeric', 'text'])],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $indicators = HealthIndicator::query()
            ->with('defaultUnit')
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('indicator_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when(isset($validated['indicator_type']), fn ($query) => $query->where('indicator_type', $validated['indicator_type']))
            ->when(isset($validated['value_kind']), fn ($query) => $query->where('value_kind', $validated['value_kind']))
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('indicator_code')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => HealthIndicatorResource::collection($indicators->items())->resolve($request),
            'meta' => [
                'current_page' => $indicators->currentPage(),
                'per_page' => $indicators->perPage(),
                'total' => $indicators->total(),
                'last_page' => $indicators->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $health_indicator_id): JsonResponse
    {
        $indicator = HealthIndicator::query()->with('defaultUnit')->findOrFail($health_indicator_id);

        return response()->json([
            'data' => (new HealthIndicatorResource($indicator))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $this->validateShape($validated);

        $validated['is_active'] ??= true;
        $indicator = HealthIndicator::query()->create($validated)->load('defaultUnit');

        return response()->json([
            'data' => (new HealthIndicatorResource($indicator))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $health_indicator_id): JsonResponse
    {
        $indicator = HealthIndicator::query()->findOrFail($health_indicator_id);
        $validated = $request->validate($this->rules($health_indicator_id));
        $candidate = array_merge($indicator->only([
            'indicator_code',
            'name_ar',
            'name_en',
            'indicator_type',
            'default_unit_id',
            'value_kind',
            'description',
            'is_active',
        ]), $validated);
        $this->validateShape($candidate);

        $indicator->update($validated);
        $indicator->load('defaultUnit');

        return response()->json([
            'data' => (new HealthIndicatorResource($indicator))->resolve($request),
        ]);
    }

    private function rules(?int $indicatorId = null): array
    {
        $codeRule = Rule::unique('health_indicators', 'indicator_code');
        if ($indicatorId !== null) {
            $codeRule->ignore($indicatorId, 'health_indicator_id');
        }

        return [
            'indicator_code' => [
                $indicatorId === null ? 'required' : 'sometimes',
                'string',
                'max:80',
                'regex:/^[A-Z][A-Z0-9_]*$/D',
                $codeRule,
            ],
            'name_ar' => [$indicatorId === null ? 'required' : 'sometimes', 'required', 'string', 'max:180'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:180'],
            'indicator_type' => [$indicatorId === null ? 'required' : 'sometimes', 'string', Rule::in(['laboratory', 'vital_sign', 'anthropometric', 'other'])],
            'default_unit_id' => ['sometimes', 'nullable', 'integer', 'exists:measurement_units,unit_id'],
            'value_kind' => [$indicatorId === null ? 'required' : 'sometimes', 'string', Rule::in(['numeric', 'text'])],
            'description' => ['sometimes', 'nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }

    private function validateShape(array $candidate): void
    {
        $kind = $candidate['value_kind'] ?? null;
        $unitId = $candidate['default_unit_id'] ?? null;

        if ($kind === 'numeric' && $unitId === null) {
            throw ValidationException::withMessages([
                'default_unit_id' => ['Numeric indicators require a default unit.'],
            ]);
        }
        if ($kind === 'text' && $unitId !== null) {
            throw ValidationException::withMessages([
                'default_unit_id' => ['Text indicators cannot have a default unit.'],
            ]);
        }
    }
}
