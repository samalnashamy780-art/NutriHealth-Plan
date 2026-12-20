<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DataReleaseResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'data_release_id' => $this->data_release_id,
            'data_source_id' => $this->data_source_id,
            'data_source' => $this->whenLoaded('dataSource', fn () => [
                'data_source_id' => $this->dataSource->data_source_id,
                'source_code' => $this->dataSource->source_code,
                'source_name' => $this->dataSource->source_name,
            ]),
            'version_label' => $this->version_label,
            'release_date' => $this->release_date?->toDateString(),
            'imported_at' => $this->imported_at,
            'release_status' => $this->release_status,
            'notes' => $this->notes,
            'published_at' => $this->published_at,
        ];
    }
}
