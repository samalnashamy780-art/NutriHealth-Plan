<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class NutrientCriterion extends Model
{
    protected $table = 'nutrient_criteria';

    protected $primaryKey = 'nutrient_criterion_id';

    protected $fillable = [
        'data_release_id',
        'criterion_code',
        'nutrient_id',
        'disease_stage_id',
        'intake_reference_type',
        'relationship_type',
        'recommendation_text',
        'value_min',
        'target_value',
        'value_max',
        'upper_limit_value',
        'unit_id',
        'value_basis',
        'age_min_months',
        'age_max_months',
        'sex',
        'physiological_state',
        'conditions_match',
        'applicability_conditions',
        'exceptions_and_cautions',
        'rationale',
        'source_location',
        'evidence_grade',
    ];

    protected function casts(): array
    {
        return [
            'data_release_id' => 'integer',
            'nutrient_id' => 'integer',
            'disease_stage_id' => 'integer',
            'value_min' => 'decimal:6',
            'target_value' => 'decimal:6',
            'value_max' => 'decimal:6',
            'upper_limit_value' => 'decimal:6',
            'unit_id' => 'integer',
            'age_min_months' => 'integer',
            'age_max_months' => 'integer',
            'applicability_conditions' => 'array',
        ];
    }

    public function dataRelease(): BelongsTo
    {
        return $this->belongsTo(DataRelease::class, 'data_release_id', 'data_release_id');
    }

    public function nutrient(): BelongsTo
    {
        return $this->belongsTo(Nutrient::class, 'nutrient_id', 'nutrient_id');
    }

    public function diseaseStage(): BelongsTo
    {
        return $this->belongsTo(DiseaseStage::class, 'disease_stage_id', 'disease_stage_id');
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(MeasurementUnit::class, 'unit_id', 'unit_id');
    }
}
