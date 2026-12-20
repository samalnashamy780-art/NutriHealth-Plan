<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DataSourceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'data_source_id' => $this->data_source_id,
            'source_code' => $this->source_code,
            'source_name' => $this->source_name,
            'publisher' => $this->publisher,
            'publisher_type' => $this->publisher_type,
            'description' => $this->description,
            'source_type' => $this->source_type,
            'publication_year' => $this->publication_year,
            'source_url' => $this->source_url,
            'citation_text' => $this->citation_text,
            'accessed_on' => $this->accessed_on?->toDateString(),
            'license_note' => $this->license_note,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
