<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user_food_preferences', function (Blueprint $table) {
            $table->bigInteger('user_food_preference_id')->autoIncrement();
            $table->bigInteger('user_id');
            $table->bigInteger('food_item_id')->nullable();
            $table->bigInteger('dish_id')->nullable();
            $table->string('preference_type', 10);
            $table->text('notes')->nullable();
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('user_food_preference_id');
            $table->unique(['user_id', 'food_item_id'], 'ux_user_food_preference_food');
            $table->unique(['user_id', 'dish_id'], 'ux_user_food_preference_dish');

            $table->foreign('user_id')
                ->references('user_id')
                ->on('app_users')
                ->cascadeOnDelete();
            $table->foreign('food_item_id')
                ->references('food_item_id')
                ->on('food_items');
            $table->foreign('dish_id')
                ->references('dish_id')
                ->on('dishes');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE user_food_preferences
                ADD CONSTRAINT user_food_preferences_target_check
                    CHECK ((food_item_id IS NOT NULL AND dish_id IS NULL) OR
                           (food_item_id IS NULL AND dish_id IS NOT NULL)),
                ADD CONSTRAINT user_food_preferences_type_check
                    CHECK (preference_type IN ('like', 'dislike', 'avoid'))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('user_food_preferences');
    }
};
