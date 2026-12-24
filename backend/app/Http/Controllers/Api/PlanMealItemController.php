<?php

namespace App\Http\Controllers\Api;

use App\Models\NutritionPlan;
use App\Models\PlanMeal;
use App\Models\PlanMealItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PlanMealItemController
{
    public function index(Request $request, int $nutrition_plan_id, int $plan_meal_id): JsonResponse
    {
        $meal = $this->ownedMeal($request, $nutrition_plan_id, $plan_meal_id);

        return response()->json([
            'data' => PlanMealItem::query()->where('plan_meal_id', $meal->plan_meal_id)->get(),
        ]);
    }

    public function store(Request $request, int $nutrition_plan_id, int $plan_meal_id): JsonResponse
    {
        $meal = $this->editableMeal($request, $nutrition_plan_id, $plan_meal_id);
        $validated = $request->validate([
            'food_item_id' => ['sometimes', 'nullable', 'integer', 'exists:food_items,food_item_id'],
            'recipe_id' => ['sometimes', 'nullable', 'integer', 'exists:recipes,recipe_id'],
            'planned_quantity' => ['required', 'numeric', 'gt:0'],
            'unit_id' => ['required', 'integer', 'exists:measurement_units,unit_id'],
            'planned_weight_g' => ['required', 'numeric', 'gt:0'],
            'planned_energy_kcal' => ['required', 'numeric', 'min:0'],
            'planned_nutrients' => ['sometimes', 'array'],
            'user_note' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);
        $this->validateTarget($validated);

        $item = PlanMealItem::query()->create([
            ...$validated,
            'plan_meal_id' => $meal->plan_meal_id,
            'planned_nutrients' => $validated['planned_nutrients'] ?? [],
        ]);

        return response()->json(['data' => $item], 201);
    }

    public function update(Request $request, int $nutrition_plan_id, int $plan_meal_id, int $plan_meal_item_id): JsonResponse
    {
        $meal = $this->editableMeal($request, $nutrition_plan_id, $plan_meal_id);
        $item = PlanMealItem::query()->where('plan_meal_id', $meal->plan_meal_id)->findOrFail($plan_meal_item_id);
        $validated = $request->validate([
            'food_item_id' => ['sometimes', 'nullable', 'integer', 'exists:food_items,food_item_id'],
            'recipe_id' => ['sometimes', 'nullable', 'integer', 'exists:recipes,recipe_id'],
            'planned_quantity' => ['sometimes', 'numeric', 'gt:0'],
            'unit_id' => ['sometimes', 'integer', 'exists:measurement_units,unit_id'],
            'planned_weight_g' => ['sometimes', 'numeric', 'gt:0'],
            'planned_energy_kcal' => ['sometimes', 'numeric', 'min:0'],
            'planned_nutrients' => ['sometimes', 'array'],
            'user_note' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);
        $target = [
            'food_item_id' => array_key_exists('food_item_id', $validated) ? $validated['food_item_id'] : $item->food_item_id,
            'recipe_id' => array_key_exists('recipe_id', $validated) ? $validated['recipe_id'] : $item->recipe_id,
        ];
        $this->validateTarget($target);
        $item->update($validated);

        return response()->json(['data' => $item->fresh()]);
    }

    public function destroy(Request $request, int $nutrition_plan_id, int $plan_meal_id, int $plan_meal_item_id): JsonResponse
    {
        $meal = $this->editableMeal($request, $nutrition_plan_id, $plan_meal_id);
        $item = PlanMealItem::query()->where('plan_meal_id', $meal->plan_meal_id)->findOrFail($plan_meal_item_id);
        $item->delete();

        return response()->json(null, 204);
    }

    private function ownedMeal(Request $request, int $nutritionPlanId, int $mealId): PlanMeal
    {
        $plan = NutritionPlan::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->findOrFail($nutritionPlanId);

        return PlanMeal::query()->where('nutrition_plan_id', $plan->nutrition_plan_id)->findOrFail($mealId);
    }

    private function editableMeal(Request $request, int $nutritionPlanId, int $mealId): PlanMeal
    {
        $meal = $this->ownedMeal($request, $nutritionPlanId, $mealId);
        $plan = NutritionPlan::query()->findOrFail($nutritionPlanId);
        abort_if($plan->plan_status !== 'draft', 409, 'Only draft plans can be edited.');

        return $meal;
    }

    private function validateTarget(array $target): void
    {
        $hasFood = ! empty($target['food_item_id']);
        $hasRecipe = ! empty($target['recipe_id']);
        abort_unless($hasFood xor $hasRecipe, 422, 'Exactly one of food_item_id or recipe_id is required.');
    }
}
