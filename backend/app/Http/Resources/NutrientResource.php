<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class NutrientResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'nutrient_id' => $this->nutrient_id,
            'nutrient_code' => $this->nutrient_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'nutrient_group' => $this->nutrient_group,
            'unit_id' => $this->unit_id,
            'measurement_unit' => $this->whenLoaded(
                'unit',
                fn () => (new MeasurementUnitResource($this->unit))->resolve($request),
            ),
            'description' => $this->description,
            'is_active' => $this->is_active,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
