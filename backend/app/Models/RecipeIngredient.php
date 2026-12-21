<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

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
}
