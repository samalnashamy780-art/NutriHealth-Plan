<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nutrients', function (Blueprint $table) {
            $table->bigInteger('nutrient_id')->autoIncrement();
            $table->string('nutrient_code', 80)->unique();
            $table->string('name_ar', 150);
            $table->string('name_en', 150)->nullable();
            $table->string('nutrient_group', 20);
            $table->bigInteger('unit_id');
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('nutrient_id');
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE nutrients
                ADD CONSTRAINT nutrients_group_check
                    CHECK (nutrient_group IN (
                        'energy', 'protein', 'carbohydrate', 'fat', 'fiber', 'vitamin',
                        'mineral', 'electrolyte', 'water_fluid', 'other'
                    )),
                ADD CONSTRAINT nut_code_format
                    CHECK (BINARY nutrient_code REGEXP '^[A-Z][A-Z0-9_]*$')
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('nutrients');
    }
};
