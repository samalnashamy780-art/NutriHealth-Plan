<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        DB::statement('ALTER TABLE user_health_conditions DROP FOREIGN KEY fk_user_health_conditions_condition');
        DB::statement('ALTER TABLE user_health_conditions DROP FOREIGN KEY fk_user_health_conditions_stage');
        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->dropIndex('ix_user_health_conditions_stage');
        });
        DB::statement('ALTER TABLE user_health_conditions DROP INDEX user_health_conditions_user_id_condition_key_unique');
        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->dropColumn(['condition_key', 'health_condition_id']);
        });
        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->foreign('disease_stage_id', 'fk_user_health_conditions_stage_direct')
                ->references('disease_stage_id')
                ->on('disease_stages');
        });

        DB::statement('ALTER TABLE nutrient_criteria DROP FOREIGN KEY fk_nutrient_criteria_stage');
        DB::statement('ALTER TABLE nutrient_criteria DROP FOREIGN KEY nutrient_criteria_health_condition_id_foreign');
        DB::statement('ALTER TABLE nutrient_criteria DROP FOREIGN KEY nutrient_criteria_nutrient_id_foreign');
        Schema::table('nutrient_criteria', function (Blueprint $table) {
            $table->dropIndex('ix_nutrient_criteria_condition');
            $table->dropIndex('ix_nutrient_criteria_stage_fk');
            $table->dropIndex('ix_nutrient_criteria_nutrient');
        });
        DB::statement('ALTER TABLE nutrient_criteria ADD FOREIGN KEY nutrient_criteria_nutrient_id_foreign (nutrient_id) REFERENCES nutrients(nutrient_id)');
        DB::statement('ALTER TABLE nutrient_criteria DROP CONSTRAINT nc_stage_needs_condition');
        DB::statement('ALTER TABLE nutrient_criteria DROP CONSTRAINT nc_context_shape');
        DB::statement('ALTER TABLE nutrient_criteria DROP CONSTRAINT nc_population_has_value');
        DB::statement('ALTER TABLE nutrient_criteria DROP CONSTRAINT nc_guidance_has_content');
        Schema::table('nutrient_criteria', function (Blueprint $table) {
            $table->dropColumn('health_condition_id');
        });
        Schema::table('nutrient_criteria', function (Blueprint $table) {
            $table->index(['disease_stage_id', 'review_status'], 'ix_nutrient_criteria_stage');
            $table->index('nutrient_id', 'ix_nutrient_criteria_nutrient_direct');
            $table->foreign('disease_stage_id', 'fk_nutrient_criteria_stage_direct')
                ->references('disease_stage_id')
                ->on('disease_stages');
        });
        DB::statement(<<<'SQL'
            ALTER TABLE nutrient_criteria
                ADD CONSTRAINT nc_context_shape
                    CHECK (
                        (relationship_type IS NULL AND intake_reference_type IS NOT NULL)
                        OR (relationship_type IS NOT NULL OR review_status = 'draft')
                    ),
                ADD CONSTRAINT nc_population_has_value
                    CHECK (
                        relationship_type IS NOT NULL
                        OR value_min IS NOT NULL OR target_value IS NOT NULL
                        OR value_max IS NOT NULL OR upper_limit_value IS NOT NULL
                    ),
                ADD CONSTRAINT nc_guidance_has_content
                    CHECK (
                        relationship_type IN (
                            'no_specific_recommendation',
                            'insufficient_or_conflicting_evidence'
                        )
                        OR recommendation_text IS NOT NULL OR value_min IS NOT NULL
                        OR target_value IS NOT NULL OR value_max IS NOT NULL
                        OR upper_limit_value IS NOT NULL
                    )
            SQL);

        DB::statement('ALTER TABLE indicator_criteria DROP FOREIGN KEY fk_indicator_criteria_stage');
        DB::statement('ALTER TABLE indicator_criteria DROP FOREIGN KEY indicator_criteria_health_condition_id_foreign');
        Schema::table('indicator_criteria', function (Blueprint $table) {
            $table->dropIndex('ix_indicator_criteria_condition');
            $table->dropIndex('ix_indicator_criteria_stage_fk');
        });
        Schema::table('indicator_criteria', function (Blueprint $table) {
            $table->dropColumn('health_condition_id');
        });
        Schema::table('indicator_criteria', function (Blueprint $table) {
            $table->index(['disease_stage_id', 'review_status'], 'ix_indicator_criteria_stage');
            $table->foreign('disease_stage_id', 'fk_indicator_criteria_stage_direct')
                ->references('disease_stage_id')
                ->on('disease_stages');
        });

        Schema::table('dishes', function (Blueprint $table) {
            $table->unsignedBigInteger('rating_count')->default(0);
            $table->unsignedBigInteger('rating_sum')->default(0);
        });
        DB::statement(<<<'SQL'
            ALTER TABLE dishes
                ADD CONSTRAINT dishes_rating_range
                    CHECK (
                        (rating_count = 0 AND rating_sum = 0)
                        OR (rating_count > 0
                            AND rating_sum >= rating_count
                            AND rating_sum <= rating_count * 5)
                    )
            SQL);
    }

    public function down(): void
    {
        DB::statement('ALTER TABLE dishes DROP CONSTRAINT dishes_rating_range');
        Schema::table('dishes', function (Blueprint $table) {
            $table->dropColumn(['rating_sum', 'rating_count']);
        });

        Schema::table('indicator_criteria', function (Blueprint $table) {
            $table->dropForeign('fk_indicator_criteria_stage_direct');
            $table->dropIndex('ix_indicator_criteria_stage');
        });
        Schema::table('indicator_criteria', function (Blueprint $table) {
            $table->bigInteger('health_condition_id')->nullable()->after('criterion_code');
            $table->index(
                ['health_condition_id', 'disease_stage_id', 'review_status'],
                'ix_indicator_criteria_condition',
            );
            $table->index(
                ['disease_stage_id', 'health_condition_id'],
                'ix_indicator_criteria_stage_fk',
            );
            $table->foreign(
                ['disease_stage_id', 'health_condition_id'],
                'fk_indicator_criteria_stage',
            )->references(['disease_stage_id', 'health_condition_id'])->on('disease_stages');
        });

        Schema::table('nutrient_criteria', function (Blueprint $table) {
            $table->dropForeign('fk_nutrient_criteria_stage_direct');
            $table->dropIndex('ix_nutrient_criteria_stage');
            $table->dropIndex('ix_nutrient_criteria_nutrient_direct');
        });
        Schema::table('nutrient_criteria', function (Blueprint $table) {
            $table->bigInteger('health_condition_id')->nullable()->after('nutrient_id');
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
            $table->foreign(
                ['disease_stage_id', 'health_condition_id'],
                'fk_nutrient_criteria_stage',
            )->references(['disease_stage_id', 'health_condition_id'])->on('disease_stages');
        });

        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->dropForeign('fk_user_health_conditions_stage_direct');
        });
        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->bigInteger('health_condition_id')->nullable()->after('user_id');
            $table->bigInteger('condition_key')
                ->nullable()
                ->storedAs('CASE WHEN allergen_id IS NULL THEN health_condition_id END')
                ->after('updated_at');
        });
        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->unique(['user_id', 'condition_key']);
            $table->foreign(
                ['health_condition_id', 'condition_category'],
                'fk_user_health_conditions_condition',
            )->references(['health_condition_id', 'condition_category'])->on('health_conditions');
            $table->index(
                ['disease_stage_id', 'health_condition_id'],
                'ix_user_health_conditions_stage',
            );
            $table->foreign(
                ['disease_stage_id', 'health_condition_id'],
                'fk_user_health_conditions_stage',
            )->references(['disease_stage_id', 'health_condition_id'])->on('disease_stages');
        });
    }
};
