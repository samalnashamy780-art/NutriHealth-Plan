<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DiseaseStage extends Model
{
    protected $table = 'disease_stages';

    protected $primaryKey = 'disease_stage_id';

    public $timestamps = false;

    protected $fillable = [
        'health_condition_id',
        'classification_system',
        'stage_code',
        'name_ar',
        'name_en',
        'stage_definition_notes',
        'display_order',
        'data_source_id',
    ];
}
