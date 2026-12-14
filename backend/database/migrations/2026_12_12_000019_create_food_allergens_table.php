<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_allergens', function (Blueprint $table) {
            $table->bigInteger('food_allergen_id')->autoIncrement();
            $table->bigInteger('food_item_id');
            $table->bigInteger('allergen_id');
            $table->string('presence_type', 20);
            $table->bigInteger('data_release_id');
            $table->text('notes')->nullable();

            $table->primary('food_allergen_id');
            $table->unique(
                ['food_item_id', 'allergen_id', 'presence_type', 'data_release_id'],
                'food_allergens_food_allergen_type_release_unique',
            );
            $table->index('allergen_id', 'ix_food_allergens_allergen');
            $table->index('data_release_id', 'ix_food_allergens_release');

            $table->foreign('food_item_id')
                ->references('food_item_id')
                ->on('food_items')
                ->cascadeOnDelete();
            $table->foreign('allergen_id')
                ->references('allergen_id')
                ->on('allergens');
            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE food_allergens
                ADD CONSTRAINT food_allergens_presence_check
                    CHECK (presence_type IN ('contains', 'may_contain', 'derived_from'))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('food_allergens');
    }
};
