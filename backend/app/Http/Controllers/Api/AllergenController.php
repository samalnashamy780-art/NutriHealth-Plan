<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\AllergenResource;
use App\Models\Allergen;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class AllergenController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $allergens = Allergen::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('allergen_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('name_ar')
            ->orderBy('allergen_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => AllergenResource::collection($allergens->items())->resolve($request),
            'meta' => [
                'current_page' => $allergens->currentPage(),
                'per_page' => $allergens->perPage(),
                'total' => $allergens->total(),
                'last_page' => $allergens->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $allergen_id): JsonResponse
    {
        $allergen = Allergen::query()->findOrFail($allergen_id);

        return response()->json([
            'data' => (new AllergenResource($allergen))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $validated['is_active'] ??= true;

        $allergen = Allergen::query()->create($validated);

        return response()->json([
            'data' => (new AllergenResource($allergen))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $allergen_id): JsonResponse
    {
        $allergen = Allergen::query()->findOrFail($allergen_id);
        $allergen->update($request->validate($this->rules($allergen_id)));

        return response()->json([
            'data' => (new AllergenResource($allergen))->resolve($request),
        ]);
    }

    private function rules(?int $allergenId = null): array
    {
        $codeRule = Rule::unique('allergens', 'allergen_code');
        if ($allergenId !== null) {
            $codeRule->ignore($allergenId, 'allergen_id');
        }

        return [
            'allergen_code' => [
                $allergenId === null ? 'sometimes' : 'sometimes',
                'nullable',
                'string',
                'max:80',
                'regex:/^[A-Z][A-Z0-9_]*$/D',
                $codeRule,
            ],
            'name_ar' => [
                $allergenId === null ? 'required' : 'sometimes',
                'required',
                'string',
                'max:150',
            ],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ];
    }
}
