<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('recipe_ingredients', function (Blueprint $table) {
            $table->bigInteger('recipe_ingredient_id')->autoIncrement();
            $table->bigInteger('recipe_id');
            $table->smallInteger('sequence_no');
            $table->bigInteger('food_item_id');
            $table->decimal('quantity', 12, 4);
            $table->bigInteger('unit_id');
            $table->decimal('weight_g', 12, 4);
            $table->string('food_state', 20)->default('raw');
            $table->text('preparation_note')->nullable();

            $table->primary('recipe_ingredient_id');
            $table->unique(['recipe_id', 'sequence_no'], 'recipe_ingredients_sequence_unique');
            $table->index('recipe_id', 'ix_recipe_ingredients_recipe');
            $table->index('food_item_id', 'ix_recipe_ingredients_food');

            $table->foreign('recipe_id')
                ->references('recipe_id')
                ->on('recipes')
                ->cascadeOnDelete();
            $table->foreign('food_item_id')
                ->references('food_item_id')
                ->on('food_items');
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE recipe_ingredients
                ADD CONSTRAINT recipe_ingredients_sequence_check
                    CHECK (sequence_no > 0),
                ADD CONSTRAINT recipe_ingredients_quantity_check
                    CHECK (quantity > 0),
                ADD CONSTRAINT recipe_ingredients_weight_check
                    CHECK (weight_g > 0),
                ADD CONSTRAINT recipe_ingredients_state_check
                    CHECK (food_state IN ('raw', 'cooked', 'dried', 'frozen', 'canned', 'other'))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('recipe_ingredients');
    }
};
