<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FoodPortion extends Model
{
    protected $table = 'food_portions';

    protected $primaryKey = 'food_portion_id';

    public $timestamps = false;

    protected $fillable = [
        'food_item_id',
        'unit_id',
        'portion_label_ar',
        'portion_label_en',
        'portion_quantity',
        'food_state',
        'grams_equivalent',
        'data_release_id',
        'is_default',
    ];

    protected function casts(): array
    {
        return [
            'food_item_id' => 'integer',
            'unit_id' => 'integer',
            'portion_quantity' => 'decimal:4',
            'grams_equivalent' => 'decimal:4',
            'data_release_id' => 'integer',
            'is_default' => 'boolean',
        ];
    }

    public function foodItem(): BelongsTo
    {
        return $this->belongsTo(FoodItem::class, 'food_item_id', 'food_item_id');
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(MeasurementUnit::class, 'unit_id', 'unit_id');
    }
}
