<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\FoodGroupResource;
use App\Models\FoodGroup;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class FoodGroupController
{
    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:150'],
            'parent_group_id' => ['nullable', 'integer', 'exists:food_groups,food_group_id'],
            'is_active' => ['nullable', 'boolean'],
            'tree' => ['nullable', 'in:true,false,1,0'],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $query = FoodGroup::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('group_code', 'like', "%{$search}%")
                        ->orWhere('name_ar', 'like', "%{$search}%")
                        ->orWhere('name_en', 'like', "%{$search}%");
                });
            })
            ->when(array_key_exists('parent_group_id', $validated), fn ($query) => $query->where('parent_group_id', $validated['parent_group_id']))
            ->when($request->has('is_active'), fn ($query) => $query->where('is_active', $request->boolean('is_active')))
            ->orderBy('display_order')
            ->orderBy('food_group_id');

        if ($request->boolean('tree')) {
            $groups = $query->get();

            return response()->json([
                'data' => $this->tree($groups),
            ]);
        }

        $groups = $query->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => FoodGroupResource::collection($groups->items())->resolve($request),
            'meta' => [
                'current_page' => $groups->currentPage(),
                'per_page' => $groups->perPage(),
                'total' => $groups->total(),
                'last_page' => $groups->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $food_group_id): JsonResponse
    {
        $group = FoodGroup::query()->findOrFail($food_group_id);

        return response()->json([
            'data' => (new FoodGroupResource($group))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'parent_group_id' => ['nullable', 'integer', 'exists:food_groups,food_group_id'],
            'group_code' => ['required', 'string', 'max:80', 'unique:food_groups,group_code'],
            'name_ar' => ['required', 'string', 'max:150'],
            'name_en' => ['nullable', 'string', 'max:150'],
            'description' => ['nullable', 'string'],
            'display_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
        $validated['display_order'] ??= 0;
        $validated['is_active'] ??= true;

        $group = FoodGroup::query()->create($validated);
        $group->refresh();

        return response()->json([
            'data' => (new FoodGroupResource($group))->resolve($request),
        ], 201);
    }

    public function update(Request $request, int $food_group_id): JsonResponse
    {
        $group = FoodGroup::query()->findOrFail($food_group_id);
        $validated = $request->validate([
            'parent_group_id' => ['nullable', 'integer', 'exists:food_groups,food_group_id'],
            'group_code' => ['sometimes', 'required', 'string', 'max:80', Rule::unique('food_groups', 'group_code')->ignore($food_group_id, 'food_group_id')],
            'name_ar' => ['sometimes', 'required', 'string', 'max:150'],
            'name_en' => ['sometimes', 'nullable', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string'],
            'display_order' => ['sometimes', 'integer', 'min:0'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        if (array_key_exists('parent_group_id', $validated)
            && $validated['parent_group_id'] === $food_group_id) {
            throw ValidationException::withMessages([
                'parent_group_id' => ['A food group cannot be its own parent.'],
            ]);
        }
        if (array_key_exists('parent_group_id', $validated)
            && $validated['parent_group_id'] !== null
            && $this->isDescendant($food_group_id, (int) $validated['parent_group_id'])) {
            throw ValidationException::withMessages([
                'parent_group_id' => ['A food group cannot be assigned beneath one of its descendants.'],
            ]);
        }

        $group->update($validated);
        $group->refresh();

        return response()->json([
            'data' => (new FoodGroupResource($group))->resolve($request),
        ]);
    }

    public function destroy(int $food_group_id): JsonResponse
    {
        $group = FoodGroup::query()->findOrFail($food_group_id);
        if ($group->children()->exists()) {
            return response()->json([
                'message' => 'Food group cannot be deleted because it has child groups.',
                'code' => 'food_group_has_children',
            ], 409);
        }

        $group->delete();

        return response()->json(null, 204);
    }

    private function isDescendant(int $groupId, int $candidateParentId): bool
    {
        $cursor = $candidateParentId;
        $visited = [];

        while ($cursor !== null) {
            if ($cursor === $groupId) {
                return true;
            }
            if (isset($visited[$cursor])) {
                return true;
            }
            $visited[$cursor] = true;
            $cursor = FoodGroup::query()
                ->whereKey($cursor)
                ->value('parent_group_id');
        }

        return false;
    }

    private function tree($groups): array
    {
        $byId = [];
        foreach ($groups as $group) {
            $item = (new FoodGroupResource($group))->resolve(request());
            $item['children'] = [];
            $byId[$group->food_group_id] = $item;
        }

        $roots = [];
        foreach ($byId as $id => $item) {
            $parentId = $item['parent_group_id'];
            if ($parentId !== null && isset($byId[$parentId])) {
                $byId[$parentId]['children'][] = &$byId[$id];
            } else {
                $roots[] = &$byId[$id];
            }
        }

        return $roots;
    }
}
