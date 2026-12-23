<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class NutritionPlanResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'nutrition_plan_id' => $this->nutrition_plan_id,
            'user_id' => $this->user_id,
            'plan_name' => $this->plan_name,
            'plan_objective' => $this->plan_objective,
            'plan_status' => $this->plan_status,
            'start_date' => $this->start_date?->toDateString(),
            'end_date' => $this->end_date?->toDateString(),
            'algorithm_version' => $this->algorithm_version,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
