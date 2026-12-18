<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MeasurementUnitResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'unit_id' => $this->unit_id,
            'unit_code' => $this->unit_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'symbol' => $this->symbol,
            'dimension' => $this->dimension,
            'factor_to_base' => (string) $this->factor_to_base,
            'base_unit_code' => $this->base_unit_code,
            'is_active' => $this->is_active,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
