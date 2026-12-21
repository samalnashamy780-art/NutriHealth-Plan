<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class FoodItem extends Model
{
    protected $table = 'food_items';

    protected $primaryKey = 'food_item_id';

    public $timestamps = false;

    protected $fillable = [
        'food_code',
        'name_ar',
        'name_en',
        'food_group_id',
        'description',
        'data_release_id',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'food_group_id' => 'integer',
            'data_release_id' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function foodGroup(): BelongsTo
    {
        return $this->belongsTo(FoodGroup::class, 'food_group_id', 'food_group_id');
    }

    public function release(): BelongsTo
    {
        return $this->belongsTo(DataRelease::class, 'data_release_id', 'data_release_id');
    }

    public function portions(): HasMany
    {
        return $this->hasMany(FoodPortion::class, 'food_item_id', 'food_item_id');
    }

    public function nutrientValues(): HasMany
    {
        return $this->hasMany(FoodNutrientValue::class, 'food_item_id', 'food_item_id');
    }

    public function allergenLinks(): HasMany
    {
        return $this->hasMany(FoodAllergen::class, 'food_item_id', 'food_item_id');
    }
}
