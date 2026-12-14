<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('nutrition_profiles', function (Blueprint $table) {
            $table->bigInteger('user_id')->primary();
            $table->date('date_of_birth')->nullable();
            $table->string('sex', 12)->default('unspecified');
            $table->string('activity_level', 20)->default('moderate');
            $table->string('physiological_state', 12)->default('none');
            $table->string('nutrition_goal', 16)->default('balanced');
            $table->string('dietary_pattern', 20)->nullable();
            $table->smallInteger('preferred_meals_per_day')->nullable();
            $table->text('profile_notes')->nullable();
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->foreign('user_id', 'nutrition_profiles_user_fk')
                ->references('user_id')
                ->on('app_users')
                ->cascadeOnDelete();
        });

        DB::statement(<<<'SQL'
            ALTER TABLE nutrition_profiles
                ADD CONSTRAINT nutrition_profiles_sex_check
                    CHECK (sex IN ('female', 'male', 'unspecified')),
                ADD CONSTRAINT nutrition_profiles_activity_check
                    CHECK (activity_level IN ('sedentary', 'light', 'moderate', 'active', 'very_active')),
                ADD CONSTRAINT nutrition_profiles_state_check
                    CHECK (physiological_state IN ('none', 'pregnancy', 'lactation')),
                ADD CONSTRAINT nutrition_profiles_goal_check
                    CHECK (nutrition_goal IN ('balanced', 'maintain', 'weight_loss', 'weight_gain', 'therapeutic', 'other')),
                ADD CONSTRAINT nutrition_profiles_dietary_pattern_check
                    CHECK (dietary_pattern IN ('omnivore', 'vegetarian', 'vegan', 'pescatarian', 'flexitarian', 'other')),
                ADD CONSTRAINT nutrition_profiles_meals_per_day_check
                    CHECK (preferred_meals_per_day BETWEEN 2 AND 8),
                ADD CONSTRAINT np_state_requires_female
                    CHECK (physiological_state = 'none' OR sex = 'female')
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('nutrition_profiles');
    }
};
