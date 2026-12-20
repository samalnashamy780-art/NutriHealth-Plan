<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AllergenResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'allergen_id' => $this->allergen_id,
            'allergen_code' => $this->allergen_code,
            'name_ar' => $this->name_ar,
            'name_en' => $this->name_en,
            'description' => $this->description,
            'is_active' => $this->is_active,
        ];
    }
}
