<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Dish extends Model
{
    protected $table = 'dishes';

    protected $primaryKey = 'dish_id';

    public $timestamps = false;

    protected $fillable = [
        'dish_code',
        'name_ar',
        'name_en',
        'description',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
            'rating_count' => 'integer',
            'rating_sum' => 'integer',
        ];
    }

    public function recipes(): HasMany
    {
        return $this->hasMany(Recipe::class, 'dish_id', 'dish_id');
    }
}
