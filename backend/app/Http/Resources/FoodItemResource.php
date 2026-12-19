<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FoodItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'food_item_id' => $this->food_item_id,
            'food_code' => $this->food_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'food_group_id' => $this->food_group_id,
            'food_group' => $this->whenLoaded('foodGroup', fn () => $this->foodGroup === null
                ? null
                : [
                    'food_group_id' => $this->foodGroup->food_group_id,
                    'name_ar' => $this->foodGroup->name_ar,
                    'name_en' => $this->foodGroup->name_en,
                ]),
            'description' => $this->description,
            'data_release_id' => $this->data_release_id,
            'data_release' => $this->whenLoaded('release', fn () => [
                'data_release_id' => $this->release->data_release_id,
                'version_label' => $this->release->version_label,
                'release_status' => $this->release->release_status,
            ]),
            'is_active' => $this->is_active,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
