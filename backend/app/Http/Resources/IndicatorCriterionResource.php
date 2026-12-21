<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class IndicatorCriterionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'indicator_criterion_id' => $this->indicator_criterion_id,
            'data_release_id' => $this->data_release_id,
            'criterion_code' => $this->criterion_code,
            'disease_stage_id' => $this->disease_stage_id,
            'health_indicator_id' => $this->health_indicator_id,
            'value_kind' => $this->value_kind,
            'indicator_purpose' => $this->indicator_purpose,
            'value_min' => $this->value_min,
            'min_inclusive' => $this->min_inclusive,
            'value_max' => $this->value_max,
            'max_inclusive' => $this->max_inclusive,
            'expected_text' => $this->expected_text,
            'unit_id' => $this->unit_id,
            'age_min_months' => $this->age_min_months,
            'age_max_months' => $this->age_max_months,
            'sex' => $this->sex,
            'physiological_state' => $this->physiological_state,
            'exceptions_and_cautions' => $this->exceptions_and_cautions,
            'rationale' => $this->rationale,
            'source_location' => $this->source_location,
            'evidence_grade' => $this->evidence_grade,
            'review_status' => $this->review_status,
            'health_condition' => $this->whenLoaded('diseaseStage', fn () => $this->diseaseStage?->healthCondition === null
                ? null
                : [
                    'health_condition_id' => $this->diseaseStage->healthCondition->health_condition_id,
                    'condition_code' => $this->diseaseStage->healthCondition->condition_code,
                    'name_ar' => $this->diseaseStage->healthCondition->name_ar,
                    'name_en' => $this->diseaseStage->healthCondition->name_en,
                ]),
            'disease_stage' => $this->whenLoaded('diseaseStage', fn () => $this->diseaseStage === null
                ? null
                : [
                    'disease_stage_id' => $this->diseaseStage->disease_stage_id,
                    'stage_code' => $this->diseaseStage->stage_code,
                    'name_ar' => $this->diseaseStage->name_ar,
                    'name_en' => $this->diseaseStage->name_en,
                    'health_condition' => [
                        'health_condition_id' => $this->diseaseStage->healthCondition->health_condition_id,
                        'condition_code' => $this->diseaseStage->healthCondition->condition_code,
                        'name_ar' => $this->diseaseStage->healthCondition->name_ar,
                        'name_en' => $this->diseaseStage->healthCondition->name_en,
                    ],
                ]),
            'health_indicator' => $this->whenLoaded('healthIndicator', fn () => [
                'health_indicator_id' => $this->healthIndicator->health_indicator_id,
                'indicator_code' => $this->healthIndicator->indicator_code,
                'name_ar' => $this->healthIndicator->name_ar,
                'name_en' => $this->healthIndicator->name_en,
                'value_kind' => $this->healthIndicator->value_kind,
            ]),
            'unit' => $this->whenLoaded('unit', fn () => $this->unit === null
                ? null
                : [
                    'unit_id' => $this->unit->unit_id,
                    'unit_code' => $this->unit->unit_code,
                    'symbol' => $this->unit->symbol,
                    'name_ar' => $this->unit->name_ar,
                    'name_en' => $this->unit->name_en,
                ]),
            'data_release' => $this->whenLoaded('dataRelease', fn () => [
                'data_release_id' => $this->dataRelease->data_release_id,
                'version_label' => $this->dataRelease->version_label,
                'release_status' => $this->dataRelease->release_status,
                'data_source' => [
                    'data_source_id' => $this->dataRelease->dataSource->data_source_id,
                    'source_code' => $this->dataRelease->dataSource->source_code,
                    'source_name' => $this->dataRelease->dataSource->source_name,
                ],
            ]),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
