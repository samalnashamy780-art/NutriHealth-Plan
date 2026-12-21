<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class HealthObservation extends Model
{
    protected $table = 'health_observations';

    protected $primaryKey = 'observation_id';

    public $timestamps = false;

    protected $fillable = [
        'user_id',
        'health_indicator_id',
        'value_kind',
        'value_numeric',
        'value_text',
        'unit_id',
        'measured_at',
        'observation_source',
        'notes',
        'recorded_by',
    ];

    protected function casts(): array
    {
        return [
            'value_numeric' => 'decimal:6',
            'measured_at' => 'datetime',
        ];
    }
}
