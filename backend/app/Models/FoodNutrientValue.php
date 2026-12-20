<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FoodNutrientValue extends Model
{
    protected $table = 'food_nutrient_values';

    protected $primaryKey = 'food_nutrient_value_id';

    public $timestamps = false;

    protected $fillable = [
        'food_item_id',
        'nutrient_id',
        'food_state',
        'nutrient_amount',
        'basis_g',
        'data_release_id',
        'quality_note',
    ];

    protected function casts(): array
    {
        return [
            'food_item_id' => 'integer',
            'nutrient_id' => 'integer',
            'nutrient_amount' => 'decimal:8',
            'basis_g' => 'decimal:3',
            'data_release_id' => 'integer',
        ];
    }

    public function foodItem(): BelongsTo
    {
        return $this->belongsTo(FoodItem::class, 'food_item_id', 'food_item_id');
    }

    public function nutrient(): BelongsTo
    {
        return $this->belongsTo(Nutrient::class, 'nutrient_id', 'nutrient_id');
    }
}
