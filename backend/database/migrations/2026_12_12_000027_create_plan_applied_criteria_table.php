<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('plan_applied_criteria', function (Blueprint $table) {
            $table->bigInteger('plan_applied_criterion_id')->autoIncrement();
            $table->bigInteger('nutrition_plan_id');
            $table->bigInteger('nutrient_criterion_id')->nullable();
            $table->bigInteger('indicator_criterion_id')->nullable();
            $table->text('notes')->nullable();

            $table->primary('plan_applied_criterion_id');
            $table->unique(
                ['nutrition_plan_id', 'nutrient_criterion_id'],
                'plan_applied_nutrient_unique',
            );
            $table->unique(
                ['nutrition_plan_id', 'indicator_criterion_id'],
                'plan_applied_indicator_unique',
            );
            $table->index('nutrient_criterion_id', 'ix_plan_applied_nutrient');
            $table->index('indicator_criterion_id', 'ix_plan_applied_indicator');

            $table->foreign('nutrition_plan_id')
                ->references('nutrition_plan_id')
                ->on('nutrition_plans')
                ->cascadeOnDelete();
            $table->foreign('nutrient_criterion_id')
                ->references('nutrient_criterion_id')
                ->on('nutrient_criteria');
            $table->foreign('indicator_criterion_id')
                ->references('indicator_criterion_id')
                ->on('indicator_criteria');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE plan_applied_criteria
                ADD CONSTRAINT pac_exactly_one_criterion
                    CHECK (
                        (nutrient_criterion_id IS NOT NULL AND indicator_criterion_id IS NULL)
                        OR (nutrient_criterion_id IS NULL AND indicator_criterion_id IS NOT NULL)
                    )
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('plan_applied_criteria');
    }
};
