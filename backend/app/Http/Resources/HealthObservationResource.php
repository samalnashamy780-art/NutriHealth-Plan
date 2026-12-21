<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class HealthObservationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'observation_id' => $this->observation_id,
            'user_id' => $this->user_id,
            'health_indicator_id' => $this->health_indicator_id,
            'value_kind' => $this->value_kind,
            'value_numeric' => $this->value_numeric,
            'value_text' => $this->value_text,
            'unit_id' => $this->unit_id,
            'measured_at' => $this->measured_at?->toIso8601String(),
            'observation_source' => $this->observation_source,
            'notes' => $this->notes,
            'recorded_by' => $this->recorded_by,
        ];
    }
}
