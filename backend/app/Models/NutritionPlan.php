<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class NutritionPlan extends Model
{
    protected $table = 'nutrition_plans';

    protected $primaryKey = 'nutrition_plan_id';

    protected $fillable = [
        'user_id',
        'plan_name',
        'plan_objective',
        'plan_status',
        'start_date',
        'end_date',
        'algorithm_version',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'start_date' => 'date:Y-m-d',
            'end_date' => 'date:Y-m-d',
        ];
    }
}
