<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class DataRelease extends Model
{
    protected $table = 'data_releases';

    protected $primaryKey = 'data_release_id';

    public $timestamps = false;

    protected $fillable = [
        'data_source_id',
        'version_label',
        'release_date',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'data_source_id' => 'integer',
            'release_date' => 'date:Y-m-d',
            'imported_at' => 'datetime',
            'published_at' => 'datetime',
        ];
    }

    public function dataSource(): BelongsTo
    {
        return $this->belongsTo(DataSource::class, 'data_source_id', 'data_source_id');
    }

    public function nutrientCriteria(): HasMany
    {
        return $this->hasMany(NutrientCriterion::class, 'data_release_id', 'data_release_id');
    }

    public function indicatorCriteria(): HasMany
    {
        return $this->hasMany(IndicatorCriterion::class, 'data_release_id', 'data_release_id');
    }
}
