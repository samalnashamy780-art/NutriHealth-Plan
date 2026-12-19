<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DataRelease extends Model
{
    protected $table = 'data_releases';

    protected $primaryKey = 'data_release_id';

    public $timestamps = false;
}
