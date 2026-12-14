<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('health_conditions', function (Blueprint $table) {
            $table->bigInteger('health_condition_id')->autoIncrement();
            $table->string('condition_code', 80)->nullable()->unique();
            $table->string('name_ar', 180);
            $table->string('name_en', 180)->nullable();
            $table->string('condition_category', 24)->default('other');
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('health_condition_id');
            $table->unique(
                ['health_condition_id', 'condition_category'],
                'health_conditions_id_category_unique',
            );
        });

        DB::statement(<<<'SQL'
            ALTER TABLE health_conditions
                ADD CONSTRAINT health_conditions_category_check
                    CHECK (condition_category IN (
                        'allergy', 'metabolic', 'endocrine', 'cardiovascular', 'renal',
                        'hepatic', 'gastrointestinal', 'musculoskeletal', 'hematological',
                        'oncological', 'nutritional_deficiency', 'other'
                    ))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('health_conditions');
    }
};
