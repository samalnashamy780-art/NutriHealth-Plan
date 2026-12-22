<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RecipeIngredient extends Model
{
    protected $table = 'recipe_ingredients';

    protected $primaryKey = 'recipe_ingredient_id';

    public $timestamps = false;

    protected $fillable = [
        'recipe_id',
        'sequence_no',
        'food_item_id',
        'quantity',
        'unit_id',
        'weight_g',
        'food_state',
        'preparation_note',
    ];

    public function foodItem(): BelongsTo
    {
        return $this->belongsTo(FoodItem::class, 'food_item_id', 'food_item_id');
    }
}
