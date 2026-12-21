<?php

namespace App\Http\Controllers\Api;

use App\Models\HealthCondition;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class HealthConditionController
{
    private const CATEGORIES = [
        'allergy', 'metabolic', 'endocrine', 'cardiovascular', 'renal',
        'hepatic', 'gastrointestinal', 'musculoskeletal', 'hematological',
        'oncological', 'nutritional_deficiency', 'other',
    ];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'condition_category' => ['nullable', 'string', Rule::in(self::CATEGORIES)],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $conditions = HealthCondition::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('condition_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when(isset($validated['condition_category']), fn ($query) => $query->where('condition_category', $validated['condition_category']))
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('name_ar')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json(['data' => $conditions->items(), 'meta' => [
            'current_page' => $conditions->currentPage(),
            'per_page' => $conditions->perPage(),
            'total' => $conditions->total(),
            'last_page' => $conditions->lastPage(),
        ]]);
    }

    public function show(int $health_condition_id): JsonResponse
    {
        return response()->json([
            'data' => HealthCondition::query()->findOrFail($health_condition_id),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $validated['is_active'] ??= true;
        $condition = HealthCondition::query()->create($validated);

        return response()->json(['data' => $condition], 201);
    }

    public function update(Request $request, int $health_condition_id): JsonResponse
    {
        $condition = HealthCondition::query()->findOrFail($health_condition_id);
        $condition->update($request->validate($this->rules($health_condition_id)));

        return response()->json(['data' => $condition]);
    }

    private function rules(?int $conditionId = null): array
    {
        $code = Rule::unique('health_conditions', 'condition_code');
        if ($conditionId !== null) {
            $code->ignore($conditionId, 'health_condition_id');
        }

        return [
            'condition_code' => [$conditionId === null ? 'sometimes' : 'sometimes', 'nullable', 'string', 'max:80', 'regex:/^[A-Z][A-Z0-9_]*$/D', $code],
            'name_ar' => [$conditionId === null ? 'required' : 'sometimes', 'required', 'string', 'max:180'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:180'],
            'condition_category' => [$conditionId === null ? 'required' : 'sometimes', 'string', Rule::in(self::CATEGORIES)],
            'description' => ['sometimes', 'nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
