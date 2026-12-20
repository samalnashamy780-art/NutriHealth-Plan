<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\MeasurementUnitResource;
use App\Http\Resources\NutrientResource;
use App\Models\MeasurementUnit;
use App\Models\Nutrient;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class NutrientController
{
    private const GROUPS = [
        'energy',
        'protein',
        'carbohydrate',
        'fat',
        'fiber',
        'vitamin',
        'mineral',
        'electrolyte',
        'water_fluid',
        'other',
    ];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'nutrient_group' => ['nullable', 'string', Rule::in(self::GROUPS)],
            'unit_id' => ['nullable', 'integer', 'exists:measurement_units,unit_id'],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $nutrients = Nutrient::query()
            ->with('unit')
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('nutrient_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when(
                isset($validated['nutrient_group']),
                fn ($query) => $query->where('nutrient_group', $validated['nutrient_group']),
            )
            ->when(isset($validated['unit_id']), fn ($query) => $query->where('unit_id', $validated['unit_id']))
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('nutrient_group')
            ->orderBy('nutrient_code')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => NutrientResource::collection($nutrients->items())->resolve($request),
            'meta' => [
                'current_page' => $nutrients->currentPage(),
                'per_page' => $nutrients->perPage(),
                'total' => $nutrients->total(),
                'last_page' => $nutrients->lastPage(),
            ],
        ]);
    }

    public function lookups(Request $request): JsonResponse
    {
        $units = MeasurementUnit::query()
            ->where('is_active', true)
            ->orderBy('unit_code')
            ->get();

        return response()->json([
            'data' => [
                'measurement_units' => MeasurementUnitResource::collection($units)->resolve($request),
            ],
        ]);
    }

    public function show(Request $request, int $nutrient_id): JsonResponse
    {
        $nutrient = Nutrient::query()
            ->with('unit')
            ->findOrFail($nutrient_id);

        return response()->json([
            'data' => (new NutrientResource($nutrient))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $validated['is_active'] ??= true;

        $nutrient = Nutrient::query()->create($validated)->load('unit');

        return response()->json([
            'data' => (new NutrientResource($nutrient))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $nutrient_id): JsonResponse
    {
        $nutrient = Nutrient::query()->findOrFail($nutrient_id);
        $nutrient->update($request->validate($this->rules($nutrient_id)));
        $nutrient->load('unit');

        return response()->json([
            'data' => (new NutrientResource($nutrient))->resolve($request),
        ]);
    }

    private function rules(?int $nutrientId = null): array
    {
        $codeRule = Rule::unique('nutrients', 'nutrient_code');
        if ($nutrientId !== null) {
            $codeRule->ignore($nutrientId, 'nutrient_id');
        }

        return [
            'nutrient_code' => [
                $nutrientId === null ? 'required' : 'sometimes',
                'string',
                'max:80',
                'regex:/^[A-Z][A-Z0-9_]*$/D',
                $codeRule,
            ],
            'name_ar' => [
                $nutrientId === null ? 'required' : 'sometimes',
                'required',
                'string',
                'max:150',
            ],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:150'],
            'nutrient_group' => [
                $nutrientId === null ? 'required' : 'sometimes',
                'string',
                Rule::in(self::GROUPS),
            ],
            'unit_id' => [
                $nutrientId === null ? 'required' : 'sometimes',
                'integer',
                Rule::exists('measurement_units', 'unit_id')
                    ->where(fn (Builder $query) => $query->where('is_active', true)),
            ],
            'description' => ['sometimes', 'nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
