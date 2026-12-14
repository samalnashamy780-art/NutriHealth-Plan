<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('plan_meal_items', function (Blueprint $table) {
            $table->bigInteger('plan_meal_item_id')->autoIncrement();
            $table->bigInteger('plan_meal_id');
            $table->bigInteger('food_item_id')->nullable();
            $table->bigInteger('recipe_id')->nullable();
            $table->decimal('planned_quantity', 12, 4);
            $table->bigInteger('unit_id');
            $table->decimal('planned_weight_g', 12, 4);
            $table->decimal('planned_energy_kcal', 14, 4);
            $table->json('planned_nutrients')->default('{}');
            $table->bigInteger('actual_food_item_id')->nullable();
            $table->bigInteger('actual_recipe_id')->nullable();
            $table->decimal('actual_quantity', 12, 4)->nullable();
            $table->bigInteger('actual_unit_id')->nullable();
            $table->decimal('actual_weight_g', 12, 4)->nullable();
            $table->string('consumption_status', 20)->default('not_recorded');
            $table->dateTime('consumed_at')->nullable();
            $table->text('user_note')->nullable();

            $table->primary('plan_meal_item_id');
            $table->index('plan_meal_id', 'ix_plan_meal_items_meal');

            $table->foreign('plan_meal_id')
                ->references('plan_meal_id')
                ->on('plan_meals')
                ->cascadeOnDelete();
            $table->foreign('food_item_id')
                ->references('food_item_id')
                ->on('food_items');
            $table->foreign('recipe_id')
                ->references('recipe_id')
                ->on('recipes');
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
            $table->foreign('actual_food_item_id')
                ->references('food_item_id')
                ->on('food_items');
            $table->foreign('actual_recipe_id')
                ->references('recipe_id')
                ->on('recipes');
            $table->foreign('actual_unit_id')
                ->references('unit_id')
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE plan_meal_items
                ADD CONSTRAINT plan_meal_items_planned_quantity_check
                    CHECK (planned_quantity > 0),
                ADD CONSTRAINT plan_meal_items_planned_weight_check
                    CHECK (planned_weight_g > 0),
                ADD CONSTRAINT plan_meal_items_planned_energy_check
                    CHECK (planned_energy_kcal >= 0),
                ADD CONSTRAINT plan_meal_items_actual_quantity_check
                    CHECK (actual_quantity IS NULL OR actual_quantity > 0),
                ADD CONSTRAINT plan_meal_items_actual_weight_check
                    CHECK (actual_weight_g IS NULL OR actual_weight_g > 0),
                ADD CONSTRAINT plan_meal_items_status_check
                    CHECK (consumption_status IN ('not_recorded', 'consumed', 'partial', 'skipped')),
                ADD CONSTRAINT plan_meal_items_planned_target_check
                    CHECK ((food_item_id IS NOT NULL AND recipe_id IS NULL) OR
                           (food_item_id IS NULL AND recipe_id IS NOT NULL)),
                ADD CONSTRAINT plan_meal_items_actual_target_check
                    CHECK ((actual_food_item_id IS NULL AND actual_recipe_id IS NULL) OR
                           (actual_food_item_id IS NOT NULL AND actual_recipe_id IS NULL) OR
                           (actual_food_item_id IS NULL AND actual_recipe_id IS NOT NULL)),
                ADD CONSTRAINT pmi_actual_measure_complete
                    CHECK ((actual_quantity IS NULL AND actual_unit_id IS NULL AND actual_weight_g IS NULL)
                           OR (actual_quantity IS NOT NULL AND actual_unit_id IS NOT NULL
                               AND actual_weight_g IS NOT NULL)),
                ADD CONSTRAINT pmi_substitute_needs_measure
                    CHECK ((actual_food_item_id IS NULL AND actual_recipe_id IS NULL)
                           OR actual_quantity IS NOT NULL),
                ADD CONSTRAINT pmi_actuals_only_when_eaten
                    CHECK (consumption_status IN ('consumed', 'partial')
                           OR (consumed_at IS NULL AND actual_quantity IS NULL
                               AND actual_food_item_id IS NULL AND actual_recipe_id IS NULL)),
                ADD CONSTRAINT pmi_partial_needs_amount
                    CHECK (consumption_status <> 'partial' OR actual_quantity IS NOT NULL)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('plan_meal_items');
    }
};
