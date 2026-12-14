<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user_health_conditions', function (Blueprint $table) {
            $table->bigInteger('user_condition_id')->autoIncrement();
            $table->bigInteger('user_id');
            $table->bigInteger('health_condition_id');
            $table->string('condition_category', 24);
            $table->bigInteger('allergen_id')->nullable();
            $table->bigInteger('disease_stage_id')->nullable();
            $table->string('condition_status', 20)->default('current');
            $table->date('diagnosed_on')->nullable();
            $table->date('resolved_on')->nullable();
            $table->string('severity', 10)->nullable();
            $table->text('notes')->nullable();
            $table->bigInteger('recorded_by')->nullable();
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();
            $table->bigInteger('condition_key')
                ->nullable()
                ->storedAs('CASE WHEN allergen_id IS NULL THEN health_condition_id END');

            $table->primary('user_condition_id');
            $table->unique(['user_id', 'condition_key']);
            $table->unique(['user_id', 'allergen_id'], 'ux_user_health_conditions_user_allergen');
            $table->index(['user_id', 'condition_status'], 'ix_user_health_conditions_user');
            $table->index('allergen_id', 'ix_user_health_conditions_allergen');

            $table->foreign('user_id')
                ->references('user_id')
                ->on('app_users')
                ->cascadeOnDelete();
            $table->foreign(
                ['health_condition_id', 'condition_category'],
                'fk_user_health_conditions_condition',
            )
                ->references(['health_condition_id', 'condition_category'])
                ->on('health_conditions');
            $table->foreign('allergen_id', 'fk_user_health_conditions_allergen')
                ->references('allergen_id')
                ->on('allergens');
            $table->foreign('recorded_by')
                ->references('user_id')
                ->on('app_users');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE user_health_conditions
                ADD CONSTRAINT user_health_conditions_status_check
                    CHECK (condition_status IN ('current', 'historical', 'suspected', 'resolved')),
                ADD CONSTRAINT user_health_conditions_severity_check
                    CHECK (severity IN ('mild', 'moderate', 'severe')),
                ADD CONSTRAINT uhc_dates_order
                    CHECK (resolved_on IS NULL OR diagnosed_on IS NULL OR resolved_on >= diagnosed_on),
                ADD CONSTRAINT uhc_resolved_consistency
                    CHECK (
                        (condition_status IN ('current', 'suspected') AND resolved_on IS NULL)
                        OR (condition_status = 'resolved' AND resolved_on IS NOT NULL)
                        OR condition_status = 'historical'
                    ),
                ADD CONSTRAINT uhc_suspected_undiagnosed
                    CHECK (condition_status <> 'suspected' OR diagnosed_on IS NULL),
                ADD CONSTRAINT uhc_allergy_matches_category
                    CHECK ((condition_category = 'allergy') = (allergen_id IS NOT NULL))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('user_health_conditions');
    }
};
