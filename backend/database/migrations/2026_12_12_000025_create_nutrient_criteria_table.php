<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nutrient_criteria', function (Blueprint $table) {
            $table->bigInteger('nutrient_criterion_id')->autoIncrement();
            $table->bigInteger('data_release_id');
            $table->string('criterion_code', 100);
            $table->bigInteger('nutrient_id');
            $table->bigInteger('health_condition_id')->nullable();
            $table->bigInteger('disease_stage_id')->nullable();
            $table->string('intake_reference_type', 20)->nullable();
            $table->string('relationship_type', 40)->nullable();
            $table->text('recommendation_text')->nullable();
            $table->decimal('value_min', 18, 6)->nullable();
            $table->decimal('target_value', 18, 6)->nullable();
            $table->decimal('value_max', 18, 6)->nullable();
            $table->decimal('upper_limit_value', 18, 6)->nullable();
            $table->bigInteger('unit_id')->nullable();
            $table->string('value_basis', 36)->nullable();
            $table->integer('age_min_months')->nullable();
            $table->integer('age_max_months')->nullable();
            $table->string('sex', 6)->nullable();
            $table->string('physiological_state', 12)->nullable();
            $table->string('conditions_match', 8)->default('all');
            $table->json('applicability_conditions')->nullable();
            $table->text('exceptions_and_cautions')->nullable();
            $table->text('rationale')->nullable();
            $table->string('source_location', 150)->nullable();
            $table->string('evidence_grade', 20)->nullable();
            $table->string('review_status', 20)->default('draft');
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('nutrient_criterion_id');
            $table->unique(
                ['data_release_id', 'criterion_code'],
                'nutrient_criteria_release_code_unique',
            );
            $table->index(
                ['health_condition_id', 'disease_stage_id', 'review_status'],
                'ix_nutrient_criteria_condition',
            );
            $table->index(
                ['disease_stage_id', 'health_condition_id'],
                'ix_nutrient_criteria_stage_fk',
            );
            $table->index(
                ['nutrient_id', 'health_condition_id'],
                'ix_nutrient_criteria_nutrient',
            );

            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
            $table->foreign('nutrient_id')
                ->references('nutrient_id')
                ->on('nutrients');
            $table->foreign('health_condition_id')
                ->references('health_condition_id')
                ->on('health_conditions');
            $table->foreign(
                ['disease_stage_id', 'health_condition_id'],
                'fk_nutrient_criteria_stage',
            )
                ->references(['disease_stage_id', 'health_condition_id'])
                ->on('disease_stages');
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE nutrient_criteria
                ADD CONSTRAINT nutrient_criteria_reference_check
                    CHECK (intake_reference_type IN (
                        'ear', 'rda', 'ai', 'ul', 'amdr',
                        'guideline_target', 'guideline_limit', 'other'
                    )),
                ADD CONSTRAINT nutrient_criteria_relationship_check
                    CHECK (relationship_type IN (
                        'increase_or_ensure_adequacy', 'limit_or_reduce',
                        'modify_type_source_or_distribution', 'monitor',
                        'no_specific_recommendation', 'insufficient_or_conflicting_evidence'
                    )),
                ADD CONSTRAINT nutrient_criteria_value_min_check
                    CHECK (value_min >= 0),
                ADD CONSTRAINT nutrient_criteria_target_check
                    CHECK (target_value >= 0),
                ADD CONSTRAINT nutrient_criteria_value_max_check
                    CHECK (value_max >= 0),
                ADD CONSTRAINT nutrient_criteria_upper_limit_check
                    CHECK (upper_limit_value >= 0),
                ADD CONSTRAINT nutrient_criteria_basis_check
                    CHECK (value_basis IN (
                        'per_day', 'per_week', 'per_kg_body_weight_per_day',
                        'percent_of_total_energy', 'per_1000_kcal', 'per_meal',
                        'per_test', 'other'
                    )),
                ADD CONSTRAINT nutrient_criteria_age_min_check
                    CHECK (age_min_months >= 0),
                ADD CONSTRAINT nutrient_criteria_age_max_check
                    CHECK (age_max_months >= 0),
                ADD CONSTRAINT nutrient_criteria_sex_check
                    CHECK (sex IN ('female', 'male')),
                ADD CONSTRAINT nutrient_criteria_state_check
                    CHECK (physiological_state IN ('pregnancy', 'lactation')),
                ADD CONSTRAINT nutrient_criteria_conditions_match_check
                    CHECK (conditions_match IN ('all', 'any')),
                ADD CONSTRAINT nutrient_criteria_evidence_check
                    CHECK (evidence_grade IN ('high', 'moderate', 'low', 'very_low', 'expert_consensus')),
                ADD CONSTRAINT nutrient_criteria_review_check
                    CHECK (review_status IN ('draft', 'in_review', 'approved', 'rejected')),
                ADD CONSTRAINT nc_stage_needs_condition
                    CHECK (disease_stage_id IS NULL OR health_condition_id IS NOT NULL),
                ADD CONSTRAINT nc_context_shape
                    CHECK (
                        (health_condition_id IS NULL AND relationship_type IS NULL
                            AND intake_reference_type IS NOT NULL)
                        OR (health_condition_id IS NOT NULL
                            AND (relationship_type IS NOT NULL OR review_status = 'draft'))
                    ),
                ADD CONSTRAINT nc_population_has_value
                    CHECK (health_condition_id IS NOT NULL OR value_min IS NOT NULL
                        OR target_value IS NOT NULL OR value_max IS NOT NULL
                        OR upper_limit_value IS NOT NULL),
                ADD CONSTRAINT nc_guidance_has_content
                    CHECK (health_condition_id IS NULL
                        OR relationship_type IN (
                            'no_specific_recommendation', 'insufficient_or_conflicting_evidence'
                        )
                        OR recommendation_text IS NOT NULL OR value_min IS NOT NULL
                        OR target_value IS NOT NULL OR value_max IS NOT NULL
                        OR upper_limit_value IS NOT NULL),
                ADD CONSTRAINT nc_value_order
                    CHECK (
                        (value_min IS NULL OR target_value IS NULL OR value_min <= target_value)
                        AND (target_value IS NULL OR value_max IS NULL OR target_value <= value_max)
                        AND (value_min IS NULL OR value_max IS NULL OR value_min <= value_max)
                    ),
                ADD CONSTRAINT nc_unit_and_basis
                    CHECK (
                        (value_min IS NULL AND target_value IS NULL AND value_max IS NULL
                            AND upper_limit_value IS NULL)
                        OR (unit_id IS NOT NULL AND value_basis IS NOT NULL)
                    ),
                ADD CONSTRAINT nc_reference_type_values
                    CHECK (
                        (intake_reference_type IS NULL OR intake_reference_type NOT IN ('ear', 'rda', 'ai')
                            OR target_value IS NOT NULL)
                        AND (intake_reference_type IS NULL OR intake_reference_type <> 'amdr'
                            OR (value_min IS NOT NULL AND value_max IS NOT NULL))
                        AND (intake_reference_type IS NULL OR intake_reference_type <> 'ul'
                            OR (upper_limit_value IS NOT NULL AND target_value IS NULL
                                AND value_min IS NULL AND value_max IS NULL))
                    ),
                ADD CONSTRAINT nc_upper_limit_only_for_ul
                    CHECK (upper_limit_value IS NULL OR intake_reference_type <=> 'ul'),
                ADD CONSTRAINT nc_state_implies_female
                    CHECK (physiological_state IS NULL OR sex IS NULL OR sex = 'female'),
                ADD CONSTRAINT nc_age_order
                    CHECK (age_max_months IS NULL OR age_min_months IS NULL
                        OR age_max_months >= age_min_months)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('nutrient_criteria');
    }
};
