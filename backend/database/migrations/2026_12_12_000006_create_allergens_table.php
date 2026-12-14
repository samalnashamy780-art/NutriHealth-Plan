<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('allergens', function (Blueprint $table) {
            $table->bigInteger('allergen_id')->autoIncrement();
            $table->string('allergen_code', 80)->nullable()->unique();
            $table->string('name_ar', 150);
            $table->string('name_en', 150)->nullable();
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('allergen_id');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('allergens');
    }
};
