<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('health_observations', function (Blueprint $table) {
            $table->bigInteger('observation_id')->autoIncrement();
            $table->bigInteger('user_id');
            $table->bigInteger('health_indicator_id');
            $table->string('value_kind', 12);
            $table->decimal('value_numeric', 18, 6)->nullable();
            $table->text('value_text')->nullable();
            $table->bigInteger('unit_id')->nullable();
            $table->dateTime('measured_at');
            $table->string('observation_source', 20)->default('user');
            $table->text('notes')->nullable();
            $table->bigInteger('recorded_by')->nullable();
            $table->dateTime('created_at')->useCurrent();

            $table->primary('observation_id');
            $table->index(['user_id', 'measured_at'], 'ix_health_observations_user_date');
            $table->index(
                ['health_indicator_id', 'measured_at'],
                'ix_health_observations_indicator',
            );

            $table->foreign('user_id')
                ->references('user_id')
                ->on('app_users')
                ->cascadeOnDelete();
            $table->foreign(
                ['health_indicator_id', 'value_kind'],
                'fk_health_observations_indicator_kind',
            )
                ->references(['health_indicator_id', 'value_kind'])
                ->on('health_indicators');
            $table->foreign('unit_id')
                ->references('unit_id')
                ->on('measurement_units');
            $table->foreign('recorded_by')
                ->references('user_id')
                ->on('app_users');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE health_observations
                ADD CONSTRAINT health_observations_value_kind_check
                    CHECK (value_kind IN ('numeric', 'text')),
                ADD CONSTRAINT health_observations_source_check
                    CHECK (
                        observation_source IN ('user', 'laboratory', 'practitioner', 'imported', 'other')
                    ),
                ADD CONSTRAINT ho_value_shape
                    CHECK (
                        (
                            value_kind = 'numeric'
                            AND value_numeric IS NOT NULL
                            AND value_text IS NULL
                            AND unit_id IS NOT NULL
                        )
                        OR (
                            value_kind = 'text'
                            AND value_text IS NOT NULL
                            AND value_numeric IS NULL
                            AND unit_id IS NULL
                        )
                    )
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('health_observations');
    }
};
