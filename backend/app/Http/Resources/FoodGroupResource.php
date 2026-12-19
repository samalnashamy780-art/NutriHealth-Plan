<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FoodGroupResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'food_group_id' => $this->food_group_id,
            'parent_group_id' => $this->parent_group_id,
            'group_code' => $this->group_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'description' => $this->description,
            'display_order' => $this->display_order,
            'is_active' => $this->is_active,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
