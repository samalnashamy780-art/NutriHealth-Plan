<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('measurement_units', function (Blueprint $table) {
            $table->bigInteger('unit_id')->autoIncrement();
            $table->string('unit_code', 30)->unique();
            $table->string('name_ar', 100);
            $table->string('name_en', 100)->nullable();
            $table->string('symbol', 30);
            $table->string('dimension', 20);
            $table->decimal('factor_to_base', 20, 8)->default(1);
            $table->string('base_unit_code', 30);
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('unit_id');
            $table->unique(['unit_code', 'dimension'], 'measurement_units_code_dimension_unique');
            $table->foreign(['base_unit_code', 'dimension'], 'measurement_units_base_unit_fk')
                ->references(['unit_code', 'dimension'])
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE measurement_units
                ADD CONSTRAINT measurement_units_dimension_check
                    CHECK (dimension IN (
                        'mass', 'volume', 'count', 'energy', 'length', 'pressure', 'time',
                        'mass_concentration', 'molar_concentration', 'percentage', 'ratio',
                        'rate', 'biological_activity', 'other'
                    )),
                ADD CONSTRAINT measurement_units_factor_check
                    CHECK (factor_to_base > 0)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('measurement_units');
    }
};
