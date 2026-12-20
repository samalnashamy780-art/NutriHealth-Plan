<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class NutritionProfile extends Model
{
    protected $table = 'nutrition_profiles';

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    public $timestamps = false;

    protected $fillable = [
        'user_id',
        'date_of_birth',
        'sex',
        'activity_level',
        'physiological_state',
        'nutrition_goal',
        'dietary_pattern',
        'preferred_meals_per_day',
        'profile_notes',
    ];

    protected function casts(): array
    {
        return [
            'date_of_birth' => 'date:Y-m-d',
            'preferred_meals_per_day' => 'integer',
        ];
    }
}
