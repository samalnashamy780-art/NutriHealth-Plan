<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class HealthIndicator extends Model
{
    protected $table = 'health_indicators';

    protected $primaryKey = 'health_indicator_id';

    public $timestamps = false;

    protected $fillable = [
        'indicator_code',
        'name_ar',
        'name_en',
        'indicator_type',
        'default_unit_id',
        'value_kind',
        'description',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'default_unit_id' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function defaultUnit(): BelongsTo
    {
        return $this->belongsTo(MeasurementUnit::class, 'default_unit_id', 'unit_id');
    }
}
