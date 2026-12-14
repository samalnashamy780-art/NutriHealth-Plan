<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nutrition_plans', function (Blueprint $table) {
            $table->bigInteger('nutrition_plan_id')->autoIncrement();
            $table->bigInteger('user_id');
            $table->string('plan_name', 200);
            $table->string('plan_objective', 16);
            $table->string('plan_status', 20)->default('draft');
            $table->date('start_date');
            $table->date('end_date')->nullable();
            $table->string('algorithm_version', 80)->nullable();
            $table->text('notes')->nullable();
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('nutrition_plan_id');
            $table->index(['user_id', 'start_date', 'plan_status'], 'ix_nutrition_plans_user_dates');

            $table->foreign('user_id')
                ->references('user_id')
                ->on('app_users')
                ->cascadeOnDelete();
        });

        DB::statement(<<<'SQL'
            ALTER TABLE nutrition_plans
                ADD CONSTRAINT nutrition_plans_objective_check
                    CHECK (plan_objective IN (
                        'balanced', 'maintain', 'weight_loss', 'weight_gain', 'therapeutic', 'other'
                    )),
                ADD CONSTRAINT nutrition_plans_status_check
                    CHECK (plan_status IN ('draft', 'active', 'paused', 'completed', 'archived')),
                ADD CONSTRAINT nutrition_plans_dates_check
                    CHECK (end_date IS NULL OR end_date >= start_date)
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('nutrition_plans');
    }
};
