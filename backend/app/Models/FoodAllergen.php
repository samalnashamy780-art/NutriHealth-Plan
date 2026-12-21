<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FoodAllergen extends Model
{
    protected $table = 'food_allergens';

    protected $primaryKey = 'food_allergen_id';

    public $timestamps = false;

    protected $fillable = [
        'food_item_id',
        'allergen_id',
        'presence_type',
        'data_release_id',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'food_item_id' => 'integer',
            'allergen_id' => 'integer',
            'data_release_id' => 'integer',
        ];
    }

    public function foodItem(): BelongsTo
    {
        return $this->belongsTo(FoodItem::class, 'food_item_id', 'food_item_id');
    }

    public function allergen(): BelongsTo
    {
        return $this->belongsTo(Allergen::class, 'allergen_id', 'allergen_id');
    }
}
