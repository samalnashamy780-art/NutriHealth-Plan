<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('health_indicators', function (Blueprint $table) {
            $table->bigInteger('health_indicator_id')->autoIncrement();
            $table->string('indicator_code', 80)->unique();
            $table->string('name_ar', 180);
            $table->string('name_en', 180)->nullable();
            $table->string('indicator_type', 24);
            $table->bigInteger('default_unit_id')->nullable();
            $table->string('value_kind', 12)->default('numeric');
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('health_indicator_id');
            $table->unique(
                ['health_indicator_id', 'value_kind'],
                'health_indicators_id_value_kind_unique',
            );
            $table->foreign('default_unit_id', 'health_indicators_default_unit_fk')
                ->references('unit_id')
                ->on('measurement_units');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE health_indicators
                ADD CONSTRAINT health_indicators_type_check
                    CHECK (indicator_type IN ('laboratory', 'vital_sign', 'anthropometric', 'other')),
                ADD CONSTRAINT health_indicators_value_kind_check
                    CHECK (value_kind IN ('numeric', 'text')),
                ADD CONSTRAINT hi_unit_matches_kind
                    CHECK (
                        (value_kind = 'numeric' AND default_unit_id IS NOT NULL)
                        OR (value_kind = 'text' AND default_unit_id IS NULL)
                    ),
                ADD CONSTRAINT hi_code_format
                    CHECK (BINARY indicator_code REGEXP '^[A-Z][A-Z0-9_]*$')
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('health_indicators');
    }
};
