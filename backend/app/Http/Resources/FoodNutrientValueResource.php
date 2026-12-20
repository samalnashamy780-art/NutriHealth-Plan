<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FoodNutrientValueResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'food_nutrient_value_id' => $this->food_nutrient_value_id,
            'food_item_id' => $this->food_item_id,
            'nutrient_id' => $this->nutrient_id,
            'nutrient' => $this->whenLoaded(
                'nutrient',
                fn () => (new NutrientResource($this->nutrient))->resolve($request),
            ),
            'food_state' => $this->food_state,
            'nutrient_amount' => (string) $this->nutrient_amount,
            'basis_g' => (string) $this->basis_g,
            'data_release_id' => $this->data_release_id,
            'data_release' => $this->whenLoaded('foodItem', function (): ?array {
                $release = $this->foodItem->release;
                if ($release === null || $release->dataSource === null) {
                    return null;
                }

                return [
                    'data_release_id' => $release->data_release_id,
                    'version_label' => $release->version_label,
                    'release_status' => $release->release_status,
                    'data_source' => [
                        'data_source_id' => $release->dataSource->data_source_id,
                        'source_code' => $release->dataSource->source_code,
                        'source_name' => $release->dataSource->source_name,
                    ],
                ];
            }),
            'quality_note' => $this->quality_note,
            'created_at' => $this->created_at,
        ];
    }
}
