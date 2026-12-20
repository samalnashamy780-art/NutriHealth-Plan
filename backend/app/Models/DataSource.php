<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class DataSource extends Model
{
    protected $table = 'data_sources';

    protected $primaryKey = 'data_source_id';

    public function releases(): HasMany
    {
        return $this->hasMany(DataRelease::class, 'data_source_id', 'data_source_id');
    }
}
