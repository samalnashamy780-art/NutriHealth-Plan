<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class NutritionProfileResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'user_id' => $this->user_id,
            'date_of_birth' => $this->date_of_birth?->toDateString(),
            'sex' => $this->sex,
            'activity_level' => $this->activity_level,
            'physiological_state' => $this->physiological_state,
            'nutrition_goal' => $this->nutrition_goal,
            'dietary_pattern' => $this->dietary_pattern,
            'preferred_meals_per_day' => $this->preferred_meals_per_day,
            'profile_notes' => $this->profile_notes,
        ];
    }
}
