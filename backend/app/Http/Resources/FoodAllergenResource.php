<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FoodAllergenResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'food_allergen_id' => $this->food_allergen_id,
            'food_item_id' => $this->food_item_id,
            'allergen_id' => $this->allergen_id,
            'allergen' => $this->whenLoaded(
                'allergen',
                fn () => (new AllergenResource($this->allergen))->resolve($request),
            ),
            'presence_type' => $this->presence_type,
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
            'notes' => $this->notes,
        ];
    }
}
