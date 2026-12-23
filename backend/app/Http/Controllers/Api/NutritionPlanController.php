<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\NutritionPlanResource;
use App\Models\NutritionPlan;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class NutritionPlanController
{
    private const OBJECTIVES = [
        'balanced',
        'maintain',
        'weight_loss',
        'weight_gain',
        'therapeutic',
        'other',
    ];

    public function index(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'plan_status' => ['sometimes', 'string', Rule::in(['draft', 'active', 'paused', 'completed', 'archived'])],
            'page' => ['sometimes', 'integer', 'min:1'],
            'per_page' => ['sometimes', 'integer', 'min:1', 'max:100'],
        ]);

        $plans = NutritionPlan::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->when(isset($validated['plan_status']), fn ($query) => $query->where(
                'plan_status',
                $validated['plan_status'],
            ))
            ->orderByDesc('start_date')
            ->orderByDesc('nutrition_plan_id')
            ->paginate((int) ($validated['per_page'] ?? 25));

        return response()->json([
            'data' => NutritionPlanResource::collection($plans->items())->resolve($request),
            'meta' => [
                'current_page' => $plans->currentPage(),
                'per_page' => $plans->perPage(),
                'total' => $plans->total(),
                'last_page' => $plans->lastPage(),
            ],
        ]);
    }

    public function show(Request $request, int $nutrition_plan_id): JsonResponse
    {
        $plan = NutritionPlan::query()
            ->where('user_id', $request->user()->getAuthIdentifier())
            ->findOrFail($nutrition_plan_id);

        return response()->json([
            'data' => (new NutritionPlanResource($plan))->resolve($request),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'plan_name' => ['required', 'string', 'max:200'],
            'plan_objective' => ['required', 'string', Rule::in(self::OBJECTIVES)],
            'start_date' => ['required', 'date_format:Y-m-d'],
            'end_date' => ['sometimes', 'nullable', 'date_format:Y-m-d', 'after_or_equal:start_date'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);

        $plan = NutritionPlan::query()->create([
            ...$validated,
            'user_id' => $request->user()->getAuthIdentifier(),
            'plan_status' => 'draft',
            'algorithm_version' => null,
        ]);

        return response()->json([
            'data' => (new NutritionPlanResource($plan))->resolve($request),
        ], 201);
    }
}
