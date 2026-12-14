<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('food_groups', function (Blueprint $table) {
            $table->bigInteger('food_group_id')->autoIncrement();
            $table->bigInteger('parent_group_id')->nullable();
            $table->string('group_code', 80)->unique();
            $table->string('name_ar', 150);
            $table->string('name_en', 150)->nullable();
            $table->text('description')->nullable();
            $table->integer('display_order')->default(0);
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('food_group_id');
            $table->foreign('parent_group_id')
                ->references('food_group_id')
                ->on('food_groups');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('food_groups');
    }
};
