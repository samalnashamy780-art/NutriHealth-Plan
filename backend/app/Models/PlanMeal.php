<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PlanMeal extends Model
{
    protected $table = 'plan_meals';

    protected $primaryKey = 'plan_meal_id';

    public $timestamps = false;

    protected $fillable = [
        'nutrition_plan_id',
        'scheduled_date',
        'meal_type',
        'sequence_no',
        'target_energy_kcal',
        'user_notes',
    ];

    protected function casts(): array
    {
        return [
            'scheduled_date' => 'date:Y-m-d',
            'sequence_no' => 'integer',
            'target_energy_kcal' => 'decimal:3',
        ];
    }
}
