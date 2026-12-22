<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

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

    public function release(): BelongsTo
    {
        return $this->belongsTo(DataRelease::class, 'data_release_id', 'data_release_id');
    }

    public function ingredients(): HasMany
    {
        return $this->hasMany(RecipeIngredient::class, 'recipe_id', 'recipe_id');
    }
}
