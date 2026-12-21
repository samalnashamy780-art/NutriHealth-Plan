<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class IndicatorCriterion extends Model
{
    protected $table = 'indicator_criteria';

    protected $primaryKey = 'indicator_criterion_id';

    protected $fillable = [
        'data_release_id',
        'criterion_code',
        'disease_stage_id',
        'health_indicator_id',
        'value_kind',
        'indicator_purpose',
        'value_min',
        'min_inclusive',
        'value_max',
        'max_inclusive',
        'expected_text',
        'unit_id',
        'age_min_months',
        'age_max_months',
        'sex',
        'physiological_state',
        'exceptions_and_cautions',
        'rationale',
        'source_location',
        'evidence_grade',
    ];

    protected function casts(): array
    {
        return [
            'data_release_id' => 'integer',
            'disease_stage_id' => 'integer',
            'health_indicator_id' => 'integer',
            'value_min' => 'decimal:6',
            'min_inclusive' => 'boolean',
            'value_max' => 'decimal:6',
            'max_inclusive' => 'boolean',
            'unit_id' => 'integer',
            'age_min_months' => 'integer',
            'age_max_months' => 'integer',
        ];
    }

    public function dataRelease(): BelongsTo
    {
        return $this->belongsTo(DataRelease::class, 'data_release_id', 'data_release_id');
    }

    public function diseaseStage(): BelongsTo
    {
        return $this->belongsTo(DiseaseStage::class, 'disease_stage_id', 'disease_stage_id');
    }

    public function healthIndicator(): BelongsTo
    {
        return $this->belongsTo(HealthIndicator::class, 'health_indicator_id', 'health_indicator_id');
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(MeasurementUnit::class, 'unit_id', 'unit_id');
    }
}
