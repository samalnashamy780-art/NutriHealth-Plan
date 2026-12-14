<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('indicator_criteria', function (Blueprint $table) {
            $table->bigInteger('indicator_criterion_id')->autoIncrement();
            $table->bigInteger('data_release_id');
            $table->string('criterion_code', 100);
            $table->bigInteger('health_condition_id');
            $table->bigInteger('disease_stage_id')->nullable();
            $table->bigInteger('health_indicator_id');
            $table->string('value_kind', 12);
            $table->string('indicator_purpose', 30);
            $table->decimal('value_min', 18, 6)->nullable();
            $table->boolean('min_inclusive')->default(true);
            $table->decimal('value_max', 18, 6)->nullable();
            $table->boolean('max_inclusive')->default(true);
            $table->string('expected_text', 180)->nullable();
            $table->bigInteger('unit_id')->nullable();
            $table->integer('age_min_months')->nullable();
            $table->integer('age_max_months')->nullable();
            $table->string('sex', 6)->nullable();
            $table->string('physiological_state', 12)->nullable();
            $table->text('exceptions_and_cautions')->nullable();
            $table->text('rationale')->nullable();
            $table->string('source_location', 150)->nullable();
            $table->string('evidence_grade', 20)->nullable();
            $table->string('review_status', 20)->default('draft');
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('indicator_criterion_id');
            $table->unique(
                ['data_release_id', 'criterion_code'],
                'indicator_criteria_release_code_unique',
            );
            $table->index(
                ['health_condition_id', 'disease_stage_id', 'review_status'],
                'ix_indicator_criteria_condition',
            );
            $table->index(
                ['disease_stage_id', 'health_condition_id'],
                'ix_indicator_criteria_stage_fk',
            );
            $table->index(
                ['health_indicator_id', 'value_kind', 'indicator_purpose'],
                'ix_indicator_criteria_indicator',
            );

            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
            $table->foreign('health_condition_id')
                ->references('health_condition_id')
                ->on('health_conditions');
            $table->foreign(
                ['disease_stage_id', 'health_condition_id'],
                'fk_indicator_criteria_stage',
            )
                ->references(['disease_stage_id', 'health_condition_id'])
                ->on('disease_stages');
            $table->foreign(
                ['health_indicator_id', 'value_kind'],
                'fk_indicator_criteria_indicator_kind',
            )
                ->references(['health_indicator_id', 'value_kind'])
                ->on('health_indicators');
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE indicator_criteria
                ADD CONSTRAINT indicator_criteria_value_kind_check
                    CHECK (value_kind IN ('numeric', 'text')),
                ADD CONSTRAINT indicator_criteria_purpose_check
                    CHECK (indicator_purpose IN (
                        'diagnosis', 'staging', 'monitoring', 'target_range', 'recommendation_modifier'
                    )),
                ADD CONSTRAINT indicator_criteria_age_min_check
                    CHECK (age_min_months >= 0),
                ADD CONSTRAINT indicator_criteria_age_max_check
                    CHECK (age_max_months >= 0),
                ADD CONSTRAINT indicator_criteria_sex_check
                    CHECK (sex IN ('female', 'male')),
                ADD CONSTRAINT indicator_criteria_state_check
                    CHECK (physiological_state IN ('pregnancy', 'lactation')),
                ADD CONSTRAINT indicator_criteria_evidence_check
                    CHECK (evidence_grade IN ('high', 'moderate', 'low', 'very_low', 'expert_consensus')),
                ADD CONSTRAINT indicator_criteria_review_check
                    CHECK (review_status IN ('draft', 'in_review', 'approved', 'rejected')),
                ADD CONSTRAINT ic_value_shape
                    CHECK (
                        (value_kind = 'numeric' AND expected_text IS NULL AND unit_id IS NOT NULL
                            AND (value_min IS NOT NULL OR value_max IS NOT NULL))
                        OR (value_kind = 'text' AND expected_text IS NOT NULL
                            AND value_min IS NULL AND value_max IS NULL AND unit_id IS NULL)
                    ),
                ADD CONSTRAINT ic_bounds
                    CHECK (
                        (value_min IS NULL OR value_max IS NULL OR value_min < value_max
                            OR (value_min = value_max AND min_inclusive = TRUE AND max_inclusive = TRUE))
                        AND (value_min IS NOT NULL OR min_inclusive = TRUE)
                        AND (value_max IS NOT NULL OR max_inclusive = TRUE)
                    ),
                ADD CONSTRAINT ic_staging_needs_stage
                    CHECK (indicator_purpose <> 'staging' OR disease_stage_id IS NOT NULL),
                ADD CONSTRAINT ic_state_implies_female
                    CHECK (physiological_state IS NULL OR sex IS NULL OR sex = 'female'),
                ADD CONSTRAINT ic_age_order
                    CHECK (age_max_months IS NULL OR age_min_months IS NULL
                        OR age_max_months >= age_min_months)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('indicator_criteria');
    }
};
