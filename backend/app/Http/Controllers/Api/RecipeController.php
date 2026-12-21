<?php

namespace App\Http\Controllers\Api;

use App\Models\Recipe;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpException;

class RecipeController
{
    private const STATES = ['raw', 'cooked', 'dried', 'frozen', 'canned', 'other'];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:180'],
            'dish_id' => ['nullable', 'integer', 'exists:dishes,dish_id'],
            'approval_status' => ['nullable', 'string', Rule::in(['draft', 'in_review', 'approved', 'rejected'])],
            'page' => ['nullable', 'integer', 'min:1'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $recipes = Recipe::query()
            ->when(isset($validated['search']), function ($query) use ($validated): void {
                $search = $validated['search'];
                $query->where(function ($query) use ($search): void {
                    $query->where('recipe_title_ar', 'like', "%{$search}%")
                        ->orWhere('recipe_title_en', 'like', "%{$search}%");
                });
            })
            ->when(isset($validated['dish_id']), fn ($query) => $query->where('dish_id', $validated['dish_id']))
            ->when(isset($validated['approval_status']), fn ($query) => $query->where('approval_status', $validated['approval_status']))
            ->orderByDesc('recipe_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => collect($recipes->items())->map(fn ($recipe) => $this->serialize($recipe))->all(),
            'meta' => [
                'current_page' => $recipes->currentPage(),
                'per_page' => $recipes->perPage(),
                'total' => $recipes->total(),
                'last_page' => $recipes->lastPage(),
            ],
        ]);
    }

    public function show(int $recipe_id): JsonResponse
    {
        $recipe = Recipe::query()->findOrFail($recipe_id);

        return response()->json(['data' => $this->serialize($recipe, true)]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->rules());
        $validated['version_no'] ??= 1;
        $this->assertUniqueDishVersion($validated['dish_id'], $validated['version_no']);
        $this->assertDraftRelease($validated['data_release_id']);
        $ingredients = $validated['ingredients'] ?? [];
        unset($validated['ingredients']);
        $validated['approval_status'] = 'draft';

        $recipe = DB::transaction(function () use ($validated, $ingredients): Recipe {
            $recipe = Recipe::query()->create($validated);
            $this->replaceIngredients($recipe, $ingredients);

            return $recipe;
        });

        return response()->json(['data' => $this->serialize($recipe, true)], 201);
    }

    public function update(Request $request, int $recipe_id): JsonResponse
    {
        $recipe = Recipe::query()->lockForUpdate()->findOrFail($recipe_id);
        if ($recipe->approval_status !== 'draft') {
            throw new HttpException(409, 'Only draft recipes can be edited.');
        }
        $validated = $request->validate($this->rules($recipe_id));
        if (isset($validated['version_no'])) {
            $this->assertUniqueDishVersion($recipe->dish_id, $validated['version_no'], $recipe_id);
        }
        $this->assertDraftRelease($recipe->data_release_id);
        $ingredients = array_key_exists('ingredients', $validated) ? $validated['ingredients'] : null;
        unset($validated['ingredients'], $validated['data_release_id'], $validated['approval_status']);

        DB::transaction(function () use ($recipe, $validated, $ingredients): void {
            $recipe->update($validated);
            if ($ingredients !== null) {
                $this->replaceIngredients($recipe, $ingredients);
            }
        });

        return response()->json(['data' => $this->serialize($recipe->fresh(), true)]);
    }

    private function rules(?int $recipeId = null): array
    {
        return [
            'dish_id' => [$recipeId === null ? 'required' : 'prohibited', 'integer', 'exists:dishes,dish_id'],
            'recipe_title_ar' => [$recipeId === null ? 'required' : 'sometimes', 'string', 'max:200'],
            'recipe_title_en' => ['sometimes', 'nullable', 'string', 'max:200'],
            'version_no' => ['sometimes', 'integer', 'min:1'],
            'yield_servings' => [$recipeId === null ? 'required' : 'sometimes', 'numeric', 'gt:0'],
            'yield_weight_g' => ['sometimes', 'nullable', 'numeric', 'gt:0'],
            'preparation_text' => ['sometimes', 'nullable', 'string'],
            'data_release_id' => [$recipeId === null ? 'required' : 'prohibited', 'integer', 'exists:data_releases,data_release_id'],
            'approval_status' => ['prohibited'],
            'is_active' => ['sometimes', 'boolean'],
            'ingredients' => ['sometimes', 'array'],
            'ingredients.*.sequence_no' => ['required', 'integer', 'min:1', 'distinct'],
            'ingredients.*.food_item_id' => ['required', 'integer', 'exists:food_items,food_item_id'],
            'ingredients.*.quantity' => ['required', 'numeric', 'gt:0'],
            'ingredients.*.unit_id' => ['required', 'integer', 'exists:measurement_units,unit_id'],
            'ingredients.*.weight_g' => ['required', 'numeric', 'gt:0'],
            'ingredients.*.food_state' => ['required', 'string', Rule::in(self::STATES)],
            'ingredients.*.preparation_note' => ['sometimes', 'nullable', 'string'],
        ];
    }

    private function assertDraftRelease(int $releaseId): void
    {
        if (! DB::table('data_releases')->where('data_release_id', $releaseId)->where('release_status', 'draft')->exists()) {
            throw new HttpException(409, 'Recipes must belong to a draft data release.');
        }
    }

    private function assertUniqueDishVersion(int $dishId, int $versionNo, ?int $exceptRecipeId = null): void
    {
        $query = DB::table('recipes')
            ->where('dish_id', $dishId)
            ->where('version_no', $versionNo);
        if ($exceptRecipeId !== null) {
            $query->where('recipe_id', '<>', $exceptRecipeId);
        }

        if ($query->exists()) {
            throw ValidationException::withMessages([
                'version_no' => ['A recipe with this dish and version number already exists.'],
            ]);
        }
    }

    private function replaceIngredients(Recipe $recipe, array $ingredients): void
    {
        DB::table('recipe_ingredients')->where('recipe_id', $recipe->recipe_id)->delete();
        foreach ($ingredients as $ingredient) {
            DB::table('recipe_ingredients')->insert([
                'recipe_id' => $recipe->recipe_id,
                'sequence_no' => $ingredient['sequence_no'],
                'food_item_id' => $ingredient['food_item_id'],
                'quantity' => $ingredient['quantity'],
                'unit_id' => $ingredient['unit_id'],
                'weight_g' => $ingredient['weight_g'],
                'food_state' => $ingredient['food_state'],
                'preparation_note' => $ingredient['preparation_note'] ?? null,
            ]);
        }
    }

    private function serialize(Recipe $recipe, bool $withIngredients = false): array
    {
        $data = $recipe->toArray();
        if ($withIngredients) {
            $data['ingredients'] = DB::table('recipe_ingredients')
                ->where('recipe_id', $recipe->recipe_id)
                ->orderBy('sequence_no')
                ->get()
                ->map(fn ($row) => (array) $row)
                ->all();
        }

        return $data;
    }
}
