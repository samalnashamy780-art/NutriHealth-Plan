<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DataRelease extends Model
{
    protected $table = 'data_releases';

    protected $primaryKey = 'data_release_id';

    public $timestamps = false;

    public function dataSource(): BelongsTo
    {
        return $this->belongsTo(DataSource::class, 'data_source_id', 'data_source_id');
    }
}
