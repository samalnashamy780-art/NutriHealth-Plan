<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_items', function (Blueprint $table) {
            $table->bigInteger('food_item_id')->autoIncrement();
            $table->string('food_code', 100)->nullable()->unique();
            $table->string('name_ar', 200);
            $table->string('name_en', 200)->nullable();
            $table->bigInteger('food_group_id')->nullable();
            $table->text('description')->nullable();
            $table->bigInteger('data_release_id');
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('food_item_id');
            $table->index(['food_group_id', 'is_active'], 'ix_food_items_group');
            $table->index('name_ar', 'ix_food_items_name_ar');
            $table->index('data_release_id', 'ix_food_items_release');

            $table->foreign('food_group_id')
                ->references('food_group_id')
                ->on('food_groups');
            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('food_items');
    }
};
