<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\DishResource;
use App\Models\Dish;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class DishController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:180'],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $dishes = Dish::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('dish_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('dish_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => DishResource::collection($dishes->items())->resolve($request),
            'meta' => [
                'current_page' => $dishes->currentPage(),
                'per_page' => $dishes->perPage(),
                'total' => $dishes->total(),
                'last_page' => $dishes->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $dish_id): JsonResponse
    {
        $dish = Dish::query()->findOrFail($dish_id);

        return response()->json([
            'data' => (new DishResource($dish))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $this->rejectRatingFields($request);
        $validated = $request->validate([
            'dish_code' => ['nullable', 'string', 'max:80', 'unique:dishes,dish_code'],
            'name_ar' => ['required', 'string', 'max:180'],
            'name_en' => ['nullable', 'string', 'max:180'],
            'description' => ['nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
        $validated['is_active'] ??= true;

        $dish = Dish::query()->create($validated);
        $dish->refresh();

        return response()->json([
            'data' => (new DishResource($dish))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $dish_id): JsonResponse
    {
        $this->rejectRatingFields($request);
        $dish = Dish::query()->findOrFail($dish_id);
        $validated = $request->validate([
            'dish_code' => ['sometimes', 'nullable', 'string', 'max:80', Rule::unique('dishes', 'dish_code')->ignore($dish_id, 'dish_id')],
            'name_ar' => ['sometimes', 'required', 'string', 'max:180'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:180'],
            'description' => ['sometimes', 'nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $dish->update($validated);
        $dish->refresh();

        return response()->json([
            'data' => (new DishResource($dish))->resolve($request),
        ]);
    }

    public function destroy(int $dish_id): JsonResponse
    {
        $dish = Dish::query()->findOrFail($dish_id);
        if ($dish->recipes()->exists()) {
            return response()->json([
                'message' => 'Dish cannot be deleted because recipes reference it.',
                'code' => 'dish_has_recipes',
            ], 409);
        }
        $dish->delete();

        return response()->json(null, 204);
    }

    private function rejectRatingFields(Request $request): void
    {
        if ($request->hasAny(['rating_sum', 'rating_count', 'rating_average'])) {
            throw ValidationException::withMessages([
                'ratings' => ['Rating aggregates are read-only and cannot be supplied.'],
            ]);
        }
    }
}
