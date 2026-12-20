<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Nutrient extends Model
{
    protected $table = 'nutrients';

    protected $primaryKey = 'nutrient_id';

    protected $fillable = [
        'nutrient_code',
        'name_ar',
        'name_en',
        'nutrient_group',
        'unit_id',
        'description',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'unit_id' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(MeasurementUnit::class, 'unit_id', 'unit_id');
    }

    public function foodNutrientValues(): HasMany
    {
        return $this->hasMany(FoodNutrientValue::class, 'nutrient_id', 'nutrient_id');
    }
}
