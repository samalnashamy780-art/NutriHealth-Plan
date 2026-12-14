<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_nutrient_values', function (Blueprint $table) {
            $table->bigInteger('food_nutrient_value_id')->autoIncrement();
            $table->bigInteger('food_item_id');
            $table->bigInteger('nutrient_id');
            $table->string('food_state', 20)->default('raw');
            $table->decimal('nutrient_amount', 18, 8);
            $table->decimal('basis_g', 10, 3)->default(100);
            $table->bigInteger('data_release_id');
            $table->text('quality_note')->nullable();
            $table->dateTime('created_at')->useCurrent();

            $table->primary('food_nutrient_value_id');
            $table->unique(
                ['food_item_id', 'nutrient_id', 'food_state', 'basis_g', 'data_release_id'],
                'food_nutrient_values_unique',
            );
            $table->index(['food_item_id', 'food_state'], 'ix_food_nutrient_food');
            $table->index('nutrient_id', 'ix_food_nutrient_nutrient');
            $table->index('data_release_id', 'ix_food_nutrient_release');

            $table->foreign('food_item_id')
                ->references('food_item_id')
                ->on('food_items')
                ->cascadeOnDelete();
            $table->foreign('nutrient_id')
                ->references('nutrient_id')
                ->on('nutrients');
            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE food_nutrient_values
                ADD CONSTRAINT food_nutrient_values_state_check
                    CHECK (food_state IN ('raw', 'cooked', 'dried', 'frozen', 'canned', 'other')),
                ADD CONSTRAINT food_nutrient_values_amount_check
                    CHECK (nutrient_amount >= 0),
                ADD CONSTRAINT food_nutrient_values_basis_check
                    CHECK (basis_g > 0)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('food_nutrient_values');
    }
};
