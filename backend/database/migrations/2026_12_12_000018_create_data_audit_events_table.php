<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('data_audit_events', function (Blueprint $table) {
            $table->bigInteger('audit_event_id')->autoIncrement();
            $table->string('event_type', 20);
            $table->bigInteger('data_release_id')->nullable();
            $table->bigInteger('actor_user_id');
            $table->string('entity_type', 40)->nullable();
            $table->bigInteger('entity_id')->nullable();
            $table->string('action_name', 10)->nullable();
            $table->string('review_decision', 20)->nullable();
            $table->text('comments')->nullable();
            $table->json('old_data')->nullable();
            $table->json('new_data')->nullable();
            $table->dateTime('event_at')->useCurrent();

            $table->primary('audit_event_id');
            $table->index(['data_release_id', 'event_at'], 'ix_data_audit_release_date');
            $table->index(['entity_type', 'entity_id', 'event_at'], 'ix_data_audit_entity');

            $table->foreign('data_release_id')
                ->references('data_release_id')
                ->on('data_releases');
            $table->foreign('actor_user_id')
                ->references('user_id')
                ->on('app_users');
        });

        DB::statement(<<<'SQL'
            ALTER TABLE data_audit_events
                ADD CONSTRAINT data_audit_events_type_check
                    CHECK (event_type IN ('import', 'change', 'review', 'publish', 'archive')),
                ADD CONSTRAINT data_audit_events_entity_type_check
                    CHECK (entity_type IS NULL OR entity_type IN (
                        'data_sources', 'data_releases', 'measurement_units', 'health_conditions',
                        'health_indicators', 'disease_stages', 'nutrients', 'food_groups',
                        'food_items', 'food_nutrient_values', 'food_portions', 'food_allergens',
                        'allergens', 'dishes', 'recipes', 'recipe_ingredients',
                        'nutrient_criteria', 'indicator_criteria'
                    )),
                ADD CONSTRAINT dae_entity_pair
                    CHECK ((entity_type IS NULL AND entity_id IS NULL) OR
                           (entity_type IS NOT NULL AND entity_id IS NOT NULL)),
                ADD CONSTRAINT dae_release_required
                    CHECK (event_type = 'change' OR data_release_id IS NOT NULL),
                ADD CONSTRAINT dae_review_decision
                    CHECK ((event_type = 'review') = (review_decision IS NOT NULL)),
                ADD CONSTRAINT dae_change_shape
                    CHECK ((event_type = 'change') = (action_name IS NOT NULL)),
                ADD CONSTRAINT dae_change_has_entity
                    CHECK (event_type <> 'change' OR entity_type IS NOT NULL),
                ADD CONSTRAINT data_audit_events_action_check
                    CHECK (action_name IS NULL OR action_name IN ('create', 'update', 'delete')),
                ADD CONSTRAINT data_audit_events_review_check
                    CHECK (review_decision IS NULL OR
                           review_decision IN ('approved', 'rejected', 'needs_changes'))
            SQL);
    }

    public function down(): void
    {
        Schema::dropIfExists('data_audit_events');
    }
};
