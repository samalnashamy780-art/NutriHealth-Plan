<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class MeasurementUnit extends Model
{
    protected $table = 'measurement_units';

    protected $primaryKey = 'unit_id';

    public $timestamps = false;

    protected $fillable = [
        'unit_code',
        'name_ar',
        'name_en',
        'symbol',
        'dimension',
        'factor_to_base',
        'base_unit_code',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'factor_to_base' => 'decimal:8',
            'is_active' => 'boolean',
        ];
    }
}
