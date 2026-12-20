<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class DataSource extends Model
{
    protected $table = 'data_sources';

    protected $primaryKey = 'data_source_id';

    protected $fillable = [
        'source_code',
        'source_name',
        'publisher',
        'publisher_type',
        'description',
        'source_type',
        'publication_year',
        'source_url',
        'citation_text',
        'accessed_on',
        'license_note',
    ];

    protected function casts(): array
    {
        return [
            'publication_year' => 'integer',
            'accessed_on' => 'date:Y-m-d',
        ];
    }

    public function releases(): HasMany
    {
        return $this->hasMany(DataRelease::class, 'data_source_id', 'data_source_id');
    }
}
