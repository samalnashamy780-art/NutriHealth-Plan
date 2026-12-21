<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Recipe extends Model
{
    protected $table = 'recipes';

    protected $primaryKey = 'recipe_id';

    public $timestamps = false;

    protected $fillable = [
        'dish_id',
        'recipe_title_ar',
        'recipe_title_en',
        'version_no',
        'yield_servings',
        'yield_weight_g',
        'preparation_text',
        'data_release_id',
        'approval_status',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'yield_servings' => 'decimal:3',
            'yield_weight_g' => 'decimal:3',
            'is_active' => 'boolean',
        ];
    }
}
