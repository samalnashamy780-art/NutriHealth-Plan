<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class FoodGroup extends Model
{
    protected $table = 'food_groups';

    protected $primaryKey = 'food_group_id';

    public $timestamps = false;

    protected $fillable = [
        'parent_group_id',
        'group_code',
        'name_ar',
        'name_en',
        'description',
        'display_order',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'display_order' => 'integer',
            'is_active' => 'boolean',
        ];
    }

    public function parent(): BelongsTo
    {
        return $this->belongsTo(FoodGroup::class, 'parent_group_id', 'food_group_id');
    }

    public function children(): HasMany
    {
        return $this->hasMany(FoodGroup::class, 'parent_group_id', 'food_group_id');
    }
}
