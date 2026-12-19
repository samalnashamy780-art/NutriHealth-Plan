<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DishResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $count = (int) $this->rating_count;
        $sum = (int) $this->rating_sum;

        return [
            'dish_id' => $this->dish_id,
            'dish_code' => $this->dish_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'description' => $this->description,
            'is_active' => $this->is_active,
            'rating_count' => $count,
            'rating_sum' => $sum,
            'rating_average' => $count > 0 ? $sum / $count : null,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
