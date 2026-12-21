<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class NutrientCriterionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'nutrient_criterion_id' => $this->nutrient_criterion_id,
            'data_release_id' => $this->data_release_id,
            'criterion_code' => $this->criterion_code,
            'nutrient_id' => $this->nutrient_id,
            'disease_stage_id' => $this->disease_stage_id,
            'intake_reference_type' => $this->intake_reference_type,
            'relationship_type' => $this->relationship_type,
            'recommendation_text' => $this->recommendation_text,
            'value_min' => $this->value_min,
            'target_value' => $this->target_value,
            'value_max' => $this->value_max,
            'upper_limit_value' => $this->upper_limit_value,
            'unit_id' => $this->unit_id,
            'value_basis' => $this->value_basis,
            'age_min_months' => $this->age_min_months,
            'age_max_months' => $this->age_max_months,
            'sex' => $this->sex,
            'physiological_state' => $this->physiological_state,
            'conditions_match' => $this->conditions_match,
            'applicability_conditions' => $this->applicability_conditions,
            'exceptions_and_cautions' => $this->exceptions_and_cautions,
            'rationale' => $this->rationale,
            'source_location' => $this->source_location,
            'evidence_grade' => $this->evidence_grade,
            'review_status' => $this->review_status,
            'nutrient' => $this->whenLoaded('nutrient', fn () => [
                'nutrient_id' => $this->nutrient->nutrient_id,
                'nutrient_code' => $this->nutrient->nutrient_code,
                'name_ar' => $this->nutrient->name_ar,
                'name_en' => $this->nutrient->name_en,
            ]),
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
