<?php

namespace App\Http\Controllers\Api;

use App\Http\Resources\NutritionProfileResource;
use App\Models\NutritionProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class NutritionProfileController
{
    public function show(Request $request): JsonResponse
    {
        $profile = NutritionProfile::query()->find($request->user()->getAuthIdentifier());

        if ($profile === null) {
            return response()->json(['data' => null]);
        }

        return response()->json([
            'data' => (new NutritionProfileResource($profile))->resolve($request),
        ]);
    }

    public function upsert(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'date_of_birth' => ['sometimes', 'nullable', 'date_format:Y-m-d', 'before_or_equal:today'],
            'sex' => ['sometimes', 'string', Rule::in(['female', 'male', 'unspecified'])],
            'activity_level' => ['sometimes', 'string', Rule::in(['sedentary', 'light', 'moderate', 'active', 'very_active'])],
            'physiological_state' => ['sometimes', 'string', Rule::in(['none', 'pregnancy', 'lactation'])],
            'nutrition_goal' => ['sometimes', 'string', Rule::in(['balanced', 'maintain', 'weight_loss', 'weight_gain', 'therapeutic', 'other'])],
            'dietary_pattern' => ['sometimes', 'nullable', 'string', Rule::in(['omnivore', 'vegetarian', 'vegan', 'pescatarian', 'flexitarian', 'other'])],
            'preferred_meals_per_day' => ['sometimes', 'nullable', 'integer', 'between:2,8'],
            'profile_notes' => ['sometimes', 'nullable', 'string', 'max:10000'],
        ]);

        $userId = (int) $request->user()->getAuthIdentifier();
        $existing = NutritionProfile::query()->find($userId);
        $candidate = array_merge([
            'sex' => $existing?->sex ?? 'unspecified',
            'physiological_state' => $existing?->physiological_state ?? 'none',
        ], $validated);

        if ($candidate['physiological_state'] !== 'none'
            && $candidate['sex'] !== 'female') {
            throw ValidationException::withMessages([
                'physiological_state' => ['Pregnancy or lactation requires female sex.'],
            ]);
        }

        $profile = NutritionProfile::query()->updateOrCreate(
            ['user_id' => $userId],
            $validated,
        );

        return response()->json([
            'data' => (new NutritionProfileResource($profile))->resolve($request),
        ], $existing === null ? 201 : 200);
    }
}
