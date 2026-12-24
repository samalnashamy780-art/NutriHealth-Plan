<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PlanMealItem extends Model
{
    protected $table = 'plan_meal_items';

    protected $primaryKey = 'plan_meal_item_id';

    public $timestamps = false;

    protected $fillable = [
        'plan_meal_id',
        'food_item_id',
        'recipe_id',
        'planned_quantity',
        'unit_id',
        'planned_weight_g',
        'planned_energy_kcal',
        'planned_nutrients',
        'user_note',
    ];

    protected function casts(): array
    {
        return [
            'planned_quantity' => 'decimal:4',
            'planned_weight_g' => 'decimal:4',
            'planned_energy_kcal' => 'decimal:4',
            'planned_nutrients' => 'array',
        ];
    }
}
