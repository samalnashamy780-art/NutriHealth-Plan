<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('disease_stages', function (Blueprint $table) {
            $table->bigInteger('disease_stage_id')->autoIncrement();
            $table->bigInteger('health_condition_id');
            $table->string('classification_system', 60);
            $table->string('stage_code', 60);
            $table->string('name_ar', 180);
            $table->string('name_en', 180)->nullable();
            $table->text('stage_definition_notes')->nullable();
            $table->integer('display_order')->default(0);
            $table->bigInteger('data_source_id');
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('disease_stage_id');
            $table->unique(
                ['health_condition_id', 'classification_system', 'stage_code'],
                'disease_stages_condition_system_code_unique',
            );
            $table->unique(
                ['disease_stage_id', 'health_condition_id'],
                'disease_stages_id_condition_unique',
            );
            $table->index('data_source_id', 'ix_disease_stages_source');

            $table->foreign('health_condition_id')
                ->references('health_condition_id')
                ->on('health_conditions');
            $table->foreign('data_source_id')
                ->references('data_source_id')
                ->on('data_sources');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE disease_stages
                ADD CONSTRAINT ds_classification_code
                    CHECK (classification_system REGEXP BINARY '^[a-z0-9_]+$')
            SQL);

        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->index(
                ['disease_stage_id', 'health_condition_id'],
                'ix_user_health_conditions_stage',
            );
            $table->foreign(
                ['disease_stage_id', 'health_condition_id'],
                'fk_user_health_conditions_stage',
            )
                ->references(['disease_stage_id', 'health_condition_id'])
                ->on('disease_stages');
        });
    }

    public function down(): void
    {
        Schema::table('user_health_conditions', function (Blueprint $table) {
            $table->dropForeign('fk_user_health_conditions_stage');
            $table->dropIndex('ix_user_health_conditions_stage');
        });

        Schema::dropIfExists('disease_stages');
    }
};
