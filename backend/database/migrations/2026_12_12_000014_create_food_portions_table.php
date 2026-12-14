<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_portions', function (Blueprint $table) {
            $table->bigInteger('food_portion_id')->autoIncrement();
            $table->bigInteger('food_item_id');
            $table->bigInteger('unit_id');
            $table->string('portion_label_ar', 120);
            $table->string('portion_label_en', 120)->nullable();
            $table->decimal('portion_quantity', 12, 4)->default(1);
            $table->string('food_state', 20)->default('raw');
            $table->decimal('grams_equivalent', 12, 4);
            $table->bigInteger('data_release_id');
            $table->boolean('is_default')->default(false);
            $table->tinyInteger('default_key')
                ->nullable()
                ->storedAs('CASE WHEN is_default THEN 1 END');

            $table->primary('food_portion_id');
            $table->unique(
                ['food_item_id', 'unit_id', 'portion_quantity', 'food_state', 'data_release_id'],
                'food_portions_identity_unique',
            );
            $table->unique(
                ['food_item_id', 'data_release_id', 'default_key'],
                'food_portions_default_unique',
            );
            $table->index('data_release_id', 'ix_food_portions_release');

            $table->foreign('food_item_id')
                ->references('food_item_id')
                ->on('food_items')
                ->cascadeOnDelete();
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE food_portions
                ADD CONSTRAINT food_portions_state_check
                    CHECK (food_state IN ('raw', 'cooked', 'dried', 'frozen', 'canned', 'other')),
                ADD CONSTRAINT food_portions_quantity_check
                    CHECK (portion_quantity > 0),
                ADD CONSTRAINT food_portions_grams_check
                    CHECK (grams_equivalent > 0)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('food_portions');
    }
};
