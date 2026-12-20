<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\FoodGroupResource;
use App\Http\Resources\FoodItemResource;
use App\Http\Resources\MeasurementUnitResource;
use App\Models\FoodGroup;
use App\Models\FoodItem;
use App\Models\MeasurementUnit;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class FoodItemController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:200'],
            'food_group_id' => ['nullable', 'integer', 'exists:food_groups,food_group_id'],
            'data_release_id' => ['nullable', 'integer', 'exists:data_releases,data_release_id'],
            'is_active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $items = FoodItem::query()
            ->with(['foodGroup', 'release'])
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('food_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when(isset($validated['food_group_id']), fn ($query) => $query->where('food_group_id', $validated['food_group_id']))
            ->when(isset($validated['data_release_id']), fn ($query) => $query->where('data_release_id', $validated['data_release_id']))
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('food_item_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => FoodItemResource::collection($items->items())->resolve($request),
            'meta' => [
                'current_page' => $items->currentPage(),
                'per_page' => $items->perPage(),
                'total' => $items->total(),
                'last_page' => $items->lastPage(),
            ],
        ]);
    }

    public function lookups(Request $request): JsonResponse
    {
        $groups = FoodGroup::query()
            ->orderBy('display_order')
            ->orderBy('food_group_id')
            ->get();
        $units = MeasurementUnit::query()
            ->orderBy('unit_code')
            ->get();

        $draftReleases = DB::table('data_releases')
            ->join('data_sources', 'data_sources.data_source_id', '=', 'data_releases.data_source_id')
            ->where('data_releases.release_status', 'draft')
            ->orderByDesc('data_releases.imported_at')
            ->orderByDesc('data_releases.data_release_id')
            ->get([
                'data_releases.data_release_id',
                'data_releases.version_label',
                'data_releases.imported_at',
                'data_sources.source_code',
                'data_sources.source_name',
            ]);

        return response()->json([
            'data' => [
                'food_groups' => FoodGroupResource::collection($groups)->resolve($request),
                'measurement_units' => MeasurementUnitResource::collection($units)->resolve($request),
                'draft_releases' => $draftReleases,
            ],
        ]);
    }

    public function show(Request $request, int $food_item_id): JsonResponse
    {
        $item = FoodItem::query()
            ->with(['foodGroup', 'release'])
            ->findOrFail($food_item_id);

        return response()->json([
            'data' => (new FoodItemResource($item))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'food_code' => ['nullable', 'string', 'max:100', 'unique:food_items,food_code'],
            'name_ar' => ['required', 'string', 'max:200'],
            'name_en' => ['nullable', 'string', 'max:200'],
            'food_group_id' => ['nullable', 'integer', 'exists:food_groups,food_group_id'],
            'description' => ['nullable', 'string'],
            'data_release_id' => [
                'required',
                'integer',
                Rule::exists('data_releases', 'data_release_id')
                    ->where(fn (Builder $query) => $query->where('release_status', 'draft')),
            ],
            'is_active' => ['sometimes', 'boolean'],
        ]);
        $validated['is_active'] ??= true;

        $item = FoodItem::query()->create($validated);
        $item->load(['foodGroup', 'release']);

        return response()->json([
            'data' => (new FoodItemResource($item))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $food_item_id): JsonResponse
    {
        $item = FoodItem::query()->findOrFail($food_item_id);
        if ($item->release()->where('release_status', '!=', 'draft')->exists()) {
            return response()->json([
                'message' => 'Food items can only be changed while their data release is a draft.',
                'code' => 'food_item_release_not_draft',
            ], 409);
        }

        $validated = $request->validate([
            'food_code' => [
                'sometimes',
                'nullable',
                'string',
                'max:100',
                Rule::unique('food_items', 'food_code')->ignore($food_item_id, 'food_item_id'),
            ],
            'name_ar' => ['sometimes', 'required', 'string', 'max:200'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:200'],
            'food_group_id' => ['sometimes', 'nullable', 'integer', 'exists:food_groups,food_group_id'],
            'description' => ['sometimes', 'nullable', 'string'],
            'data_release_id' => ['prohibited'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        $item->update($validated);
        $item->load(['foodGroup', 'release']);

        return response()->json([
            'data' => (new FoodItemResource($item))->resolve($request),
        ]);
    }
}
