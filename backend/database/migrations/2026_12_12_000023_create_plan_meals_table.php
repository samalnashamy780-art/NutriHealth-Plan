<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('plan_meals', function (Blueprint $table) {
            $table->bigInteger('plan_meal_id')->autoIncrement();
            $table->bigInteger('nutrition_plan_id');
            $table->date('scheduled_date');
            $table->string('meal_type', 20);
            $table->smallInteger('sequence_no')->default(1);
            $table->decimal('target_energy_kcal', 12, 3)->nullable();
            $table->text('user_notes')->nullable();

            $table->primary('plan_meal_id');
            $table->unique(
                ['nutrition_plan_id', 'scheduled_date', 'sequence_no'],
                'plan_meals_plan_date_sequence_unique',
            );
            $table->index(['nutrition_plan_id', 'scheduled_date'], 'ix_plan_meals_date');

            $table->foreign('nutrition_plan_id')
                ->references('nutrition_plan_id')
                ->on('nutrition_plans')
                ->cascadeOnDelete();
        });

        DB::statement(<<<'SQL'
            ALTER TABLE plan_meals
                ADD CONSTRAINT plan_meals_type_check
                    CHECK (meal_type IN (
                        'breakfast', 'morning_snack', 'lunch', 'afternoon_snack', 'dinner', 'other'
                    )),
                ADD CONSTRAINT plan_meals_sequence_check
                    CHECK (sequence_no > 0),
                ADD CONSTRAINT plan_meals_energy_check
                    CHECK (target_energy_kcal IS NULL OR target_energy_kcal >= 0)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('plan_meals');
    }
};
