<?php

namespace App\Http\Controllers\Api;

use App\Models\NutritionPlan;
use App\Models\PlanMeal;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PlanMealController
{
    private const TYPES = ['breakfast', 'morning_snack', 'lunch', 'afternoon_snack', 'dinner', 'other'];

    public function index(Request $request, int $nutrition_plan_id): JsonResponse
    {
        $plan = $this->ownedPlan($request, $nutrition_plan_id);

        return response()->json([
            'data' => PlanMeal::query()
                ->where('nutrition_plan_id', $plan->nutrition_plan_id)
                ->orderBy('scheduled_date')
                ->orderBy('sequence_no')
                ->get(),
        ]);
    }

    public function store(Request $request, int $nutrition_plan_id): JsonResponse
    {
        $plan = $this->editablePlan($request, $nutrition_plan_id);
        $validated = $request->validate([
            'scheduled_date' => ['required', 'date_format:Y-m-d'],
            'meal_type' => ['required', 'string', Rule::in(self::TYPES)],
            'sequence_no' => ['required', 'integer', 'min:1'],
            'target_energy_kcal' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'user_notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);

        $meal = PlanMeal::query()->create([
            ...$validated,
            'nutrition_plan_id' => $plan->nutrition_plan_id,
        ]);

        return response()->json(['data' => $meal], 201);
    }

    public function update(Request $request, int $nutrition_plan_id, int $plan_meal_id): JsonResponse
    {
        $plan = $this->editablePlan($request, $nutrition_plan_id);
        $meal = PlanMeal::query()
            ->where('nutrition_plan_id', $plan->nutrition_plan_id)
            ->findOrFail($plan_meal_id);
        $validated = $request->validate([
            'scheduled_date' => ['sometimes', 'date_format:Y-m-d'],
            'meal_type' => ['sometimes', 'string', Rule::in(self::TYPES)],
            'sequence_no' => ['sometimes', 'integer', 'min:1'],
            'target_energy_kcal' => ['sometimes', 'nullable', 'numeric', 'min:0'],
            'user_notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);
        $meal->update($validated);

        return response()->json(['data' => $meal->fresh()]);
    }

    public function destroy(Request $request, int $nutrition_plan_id, int $plan_meal_id): JsonResponse
    {
        $plan = $this->editablePlan($request, $nutrition_plan_id);
        $meal = PlanMeal::query()
            ->where('nutrition_plan_id', $plan->nutrition_plan_id)
            ->findOrFail($plan_meal_id);
        $meal->delete();

        return response()->json(null, 204);
    }

    private function ownedPlan(Request $request, int $nutritionPlanId): NutritionPlan
    {
        return NutritionPlan::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->findOrFail($nutritionPlanId);
    }

    private function editablePlan(Request $request, int $nutritionPlanId): NutritionPlan
    {
        $plan = $this->ownedPlan($request, $nutritionPlanId);
        abort_if($plan->plan_status !== 'draft', 409, 'Only draft plans can be edited.');

        return $plan;
    }
}
