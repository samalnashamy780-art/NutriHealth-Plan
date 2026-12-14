<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('dishes', function (Blueprint $table) {
            $table->bigInteger('dish_id')->autoIncrement();
            $table->string('dish_code', 80)->nullable()->unique();
            $table->string('name_ar', 180);
            $table->string('name_en', 180)->nullable();
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('dish_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('dishes');
    }
};
