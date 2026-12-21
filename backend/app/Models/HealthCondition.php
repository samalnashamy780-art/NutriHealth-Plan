<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class HealthCondition extends Model
{
    protected $table = 'health_conditions';

    protected $primaryKey = 'health_condition_id';

    public $timestamps = false;

    protected $fillable = [
        'condition_code',
        'name_ar',
        'name_en',
        'condition_category',
        'description',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
        ];
    }
}
