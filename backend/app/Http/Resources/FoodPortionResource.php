<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FoodPortionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'food_portion_id' => $this->food_portion_id,
            'food_item_id' => $this->food_item_id,
            'unit_id' => $this->unit_id,
            'measurement_unit' => $this->whenLoaded('unit', fn () => [
                'unit_id' => $this->unit->unit_id,
                'unit_code' => $this->unit->unit_code,
                'name_ar' => $this->unit->name_ar,
                'symbol' => $this->unit->symbol,
                'dimension' => $this->unit->dimension,
            ]),
            'portion_label_ar' => $this->portion_label_ar,
            'portion_label_en' => $this->portion_label_en,
            'portion_quantity' => (string) $this->portion_quantity,
            'food_state' => $this->food_state,
            'grams_equivalent' => (string) $this->grams_equivalent,
            'data_release_id' => $this->data_release_id,
            'is_default' => $this->is_default,
        ];
    }
}
