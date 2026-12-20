<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class HealthIndicatorResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'health_indicator_id' => $this->health_indicator_id,
            'indicator_code' => $this->indicator_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'indicator_type' => $this->indicator_type,
            'default_unit_id' => $this->default_unit_id,
            'default_unit' => $this->relationLoaded('defaultUnit') && $this->defaultUnit
                ? [
                    'unit_id' => $this->defaultUnit->unit_id,
                    'unit_code' => $this->defaultUnit->unit_code,
                    'name_ar' => $this->defaultUnit->name_ar,
                    'name_en' => $this->defaultUnit->name_en,
                    'symbol' => $this->defaultUnit->symbol,
                ]
                : null,
            'value_kind' => $this->value_kind,
            'description' => $this->description,
            'is_active' => $this->is_active,
        ];
    }
}
