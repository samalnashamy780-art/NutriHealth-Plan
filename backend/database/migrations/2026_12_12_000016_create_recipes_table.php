<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('recipes', function (Blueprint $table) {
            $table->bigInteger('recipe_id')->autoIncrement();
            $table->bigInteger('dish_id');
            $table->string('recipe_title_ar', 200);
            $table->string('recipe_title_en', 200)->nullable();
            $table->integer('version_no')->default(1);
            $table->decimal('yield_servings', 10, 3)->default(1);
            $table->decimal('yield_weight_g', 12, 3)->nullable();
            $table->text('preparation_text')->nullable();
            $table->bigInteger('data_release_id');
            $table->string('approval_status', 20)->default('draft');
            $table->boolean('is_active')->default(true);
            $table->dateTime('created_at')->useCurrent();
            $table->dateTime('updated_at')->useCurrent()->useCurrentOnUpdate();

            $table->primary('recipe_id');
            $table->unique(['dish_id', 'version_no'], 'recipes_dish_version_unique');
            $table->index(
                ['dish_id', 'is_active', 'approval_status'],
                'ix_recipes_dish',
            );
            $table->index('data_release_id', 'ix_recipes_release');

            $table->foreign('dish_id')
                ->references('dish_id')
                ->on('dishes');
            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE recipes
                ADD CONSTRAINT recipes_version_check
                    CHECK (version_no > 0),
                ADD CONSTRAINT recipes_yield_servings_check
                    CHECK (yield_servings > 0),
                ADD CONSTRAINT recipes_yield_weight_check
                    CHECK (yield_weight_g IS NULL OR yield_weight_g > 0),
                ADD CONSTRAINT recipes_approval_status_check
                    CHECK (approval_status IN ('draft', 'in_review', 'approved', 'rejected'))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('recipes');
    }
};
