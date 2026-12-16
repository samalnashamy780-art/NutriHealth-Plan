<?php

namespace Database\Seeders\Synthetic;

use Closure;
use Database\Factories\SyntheticFixtureFactory;
use Faker\Generator;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use RuntimeException;

final class SyntheticDevelopmentSeeder extends Seeder
{
    public const SOURCE_CODE = 'DEV_SYNTHETIC_DATA_V1';

    private const USERS = [
        'dev-synthetic-01@fixture.invalid',
        'dev-synthetic-02@fixture.invalid',
    ];

    private const EXPECTED_COUNTS = [
        'app_users' => 2,
        'measurement_units' => 4,
        'data_sources' => 1,
        'data_releases' => 1,
        'nutrition_profiles' => 2,
        'health_conditions' => 2,
        'allergens' => 1,
        'user_health_conditions' => 2,
        'health_indicators' => 2,
        'health_observations' => 2,
        'food_groups' => 1,
        'food_items' => 2,
        'nutrients' => 2,
        'food_nutrient_values' => 4,
        'food_portions' => 2,
        'dishes' => 1,
        'recipes' => 1,
        'recipe_ingredients' => 2,
        'data_audit_events' => 1,
        'food_allergens' => 1,
        'user_food_preferences' => 2,
        'disease_stages' => 1,
        'nutrition_plans' => 1,
        'plan_meals' => 2,
        'plan_meal_items' => 2,
        'nutrient_criteria' => 1,
        'indicator_criteria' => 1,
        'plan_applied_criteria' => 2,
    ];

    public function run(): void
    {
        SyntheticDevelopmentDataGuard::assertSafeDatabase();

        if (DB::table('data_sources')->where('source_code', self::SOURCE_CODE)->exists()) {
            $this->assertExistingFixture();
            $this->command?->warn('Synthetic development dataset already exists; existing rows were retained.');

            return;
        }

        DB::transaction(function (): void {
            $this->seedFixture();
            $this->assertExistingFixture();
        });

        $this->command?->info(
            'Synthetic development data created and retained across all 28 domain tables. '
            .'Values are fabricated and must not be used as nutrition or clinical guidance.',
        );
    }

    private function seedFixture(): void
    {
        $users = [];

        foreach (self::USERS as $index => $email) {
            $users[] = $this->create('app_users', 'user_id', function ($faker) use ($email, $index): array {
                return [
                    'full_name' => 'SYNTHETIC '.$faker->name(),
                    'email' => $email,
                    'password_hash' => Hash::make(Str::random(48)),
                    'account_role' => $index === 0 ? 'member' : 'reviewer',
                    'account_status' => 'active',
                ];
            });
        }
        $userIds = array_map(fn (FixtureRecord $user): int => (int) $user->getKey(), $users);

        $units = [
            'mass' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_SYNTHETIC_GRAM',
                'name_ar' => 'وحدة اصطناعية للكتلة',
                'name_en' => 'Synthetic test gram',
                'symbol' => 'dev-g',
                'dimension' => 'mass',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_SYNTHETIC_GRAM',
                'is_active' => true,
            ]),
            'energy' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_SYNTHETIC_KCAL',
                'name_ar' => 'وحدة اصطناعية للطاقة',
                'name_en' => 'Synthetic test kilocalorie',
                'symbol' => 'dev-kcal',
                'dimension' => 'energy',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_SYNTHETIC_KCAL',
                'is_active' => true,
            ]),
            'count' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_SYNTHETIC_SERVING',
                'name_ar' => 'وحدة اصطناعية للحصة',
                'name_en' => 'Synthetic test serving',
                'symbol' => 'dev-serving',
                'dimension' => 'count',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_SYNTHETIC_SERVING',
                'is_active' => true,
            ]),
            'other' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_SYNTHETIC_OTHER',
                'name_ar' => 'وحدة اصطناعية',
                'name_en' => 'Synthetic test unit',
                'symbol' => 'dev-u',
                'dimension' => 'other',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_SYNTHETIC_OTHER',
                'is_active' => true,
            ]),
        ];

        $source = $this->create('data_sources', 'data_source_id', fn ($faker): array => [
            'source_code' => self::SOURCE_CODE,
            'source_name' => 'SYNTHETIC DEVELOPMENT FIXTURE - NOT A REAL SOURCE',
            'publisher' => 'Synthetic development data generator',
            'publisher_type' => 'internal',
            'description' => 'Entirely fabricated development fixture; no real source or nutrition facts.',
            'source_type' => 'food_database',
            'publication_year' => (int) now()->format('Y'),
            'citation_text' => 'Synthetic fixture; not a citation.',
            'license_note' => 'Synthetic development data only. Never publish or use clinically.',
        ]);
        $sourceId = (int) $source->getKey();

        $release = $this->create('data_releases', 'data_release_id', fn ($faker): array => [
            'data_source_id' => $sourceId,
            'version_label' => 'DEV_SYNTHETIC_DATA_V1',
            'release_status' => 'draft',
            'notes' => 'Fabricated development data. Keep as draft; never publish.',
        ]);
        $releaseId = (int) $release->getKey();

        foreach ($users as $index => $user) {
            $this->create(
                'nutrition_profiles',
                'user_id',
                fn ($faker): array => [
                    'user_id' => $userIds[$index],
                    'date_of_birth' => $faker->dateTimeBetween('-65 years', '-20 years')->format('Y-m-d'),
                    'sex' => $index === 0 ? 'female' : 'male',
                    'activity_level' => $faker->randomElement(['sedentary', 'light', 'moderate', 'active', 'very_active']),
                    'physiological_state' => $index === 0 ? 'pregnancy' : 'none',
                    'nutrition_goal' => $faker->randomElement(['balanced', 'maintain', 'weight_loss', 'weight_gain', 'other']),
                    'dietary_pattern' => $faker->randomElement(['omnivore', 'vegetarian', 'vegan', 'pescatarian', 'flexitarian']),
                    'preferred_meals_per_day' => $faker->numberBetween(2, 6),
                    'profile_notes' => 'Synthetic development profile; not a real person.',
                ],
                false,
            );
        }

        $metabolicCondition = $this->create('health_conditions', 'health_condition_id', fn ($faker): array => [
            'condition_code' => 'DEV_SYNTHETIC_METABOLIC',
            'name_ar' => 'حالة أيضية اصطناعية',
            'name_en' => 'Synthetic metabolic condition',
            'condition_category' => 'metabolic',
            'description' => 'Fabricated test category; not a diagnosis.',
            'is_active' => true,
        ]);
        $allergyCondition = $this->create('health_conditions', 'health_condition_id', fn ($faker): array => [
            'condition_code' => 'DEV_SYNTHETIC_ALLERGY',
            'name_ar' => 'حساسية اصطناعية',
            'name_en' => 'Synthetic allergy',
            'condition_category' => 'allergy',
            'description' => 'Fabricated test category; not a diagnosis.',
            'is_active' => true,
        ]);
        $metabolicConditionId = (int) $metabolicCondition->getKey();
        $allergyConditionId = (int) $allergyCondition->getKey();

        $allergen = $this->create('allergens', 'allergen_id', fn ($faker): array => [
            'allergen_code' => 'DEV_SYNTHETIC_ALLERGEN',
            'name_ar' => 'مسبب حساسية اصطناعي',
            'name_en' => 'Synthetic allergen',
            'description' => 'Fabricated test record; not a real allergen.',
            'is_active' => true,
        ]);
        $allergenId = (int) $allergen->getKey();

        $stage = $this->create('disease_stages', 'disease_stage_id', fn ($faker): array => [
            'health_condition_id' => $metabolicConditionId,
            'classification_system' => 'dev_synthetic',
            'stage_code' => 'S1',
            'name_ar' => 'مرحلة اصطناعية',
            'name_en' => 'Synthetic stage',
            'stage_definition_notes' => 'Fabricated test stage; no clinical meaning.',
            'display_order' => 1,
            'data_source_id' => $sourceId,
        ]);
        $stageId = (int) $stage->getKey();

        $numericIndicator = $this->create('health_indicators', 'health_indicator_id', fn ($faker): array => [
            'indicator_code' => 'DEV_SYNTHETIC_NUMERIC',
            'name_ar' => 'مؤشر رقمي اصطناعي',
            'name_en' => 'Synthetic numeric indicator',
            'indicator_type' => 'other',
            'default_unit_id' => (int) $units['other']->getKey(),
            'value_kind' => 'numeric',
            'description' => 'Fabricated indicator with no medical meaning.',
            'is_active' => true,
        ]);
        $textIndicator = $this->create('health_indicators', 'health_indicator_id', fn ($faker): array => [
            'indicator_code' => 'DEV_SYNTHETIC_TEXT',
            'name_ar' => 'مؤشر نصي اصطناعي',
            'name_en' => 'Synthetic text indicator',
            'indicator_type' => 'other',
            'default_unit_id' => null,
            'value_kind' => 'text',
            'description' => 'Fabricated indicator with no medical meaning.',
            'is_active' => true,
        ]);
        $numericIndicatorId = (int) $numericIndicator->getKey();
        $textIndicatorId = (int) $textIndicator->getKey();

        $this->create('health_observations', 'observation_id', fn ($faker): array => [
            'user_id' => $userIds[0],
            'health_indicator_id' => $numericIndicatorId,
            'value_kind' => 'numeric',
            'value_numeric' => $faker->randomFloat(3, 10, 90),
            'value_text' => null,
            'unit_id' => (int) $units['other']->getKey(),
            'measured_at' => $faker->dateTimeBetween('-30 days', 'now')->format('Y-m-d H:i:s'),
            'observation_source' => 'other',
            'notes' => 'Synthetic observation; no clinical meaning.',
            'recorded_by' => $userIds[1],
        ]);
        $this->create('health_observations', 'observation_id', fn ($faker): array => [
            'user_id' => $userIds[1],
            'health_indicator_id' => $textIndicatorId,
            'value_kind' => 'text',
            'value_numeric' => null,
            'value_text' => 'SYNTHETIC_'.$faker->lexify('????'),
            'unit_id' => null,
            'measured_at' => $faker->dateTimeBetween('-30 days', 'now')->format('Y-m-d H:i:s'),
            'observation_source' => 'other',
            'notes' => 'Synthetic observation; no clinical meaning.',
            'recorded_by' => $userIds[1],
        ]);

        $group = $this->create('food_groups', 'food_group_id', fn ($faker): array => [
            'group_code' => 'DEV_SYNTHETIC_GROUP',
            'name_ar' => 'مجموعة طعام اصطناعية',
            'name_en' => 'Synthetic food group',
            'description' => 'Fabricated development group.',
            'display_order' => 1,
            'is_active' => true,
        ]);
        $groupId = (int) $group->getKey();

        $foods = [];
        foreach ([1, 2] as $index) {
            $foods[] = $this->create('food_items', 'food_item_id', fn ($faker): array => [
                'food_code' => 'DEV_SYNTHETIC_FOOD_'.$index,
                'name_ar' => 'طعام اصطناعي '.$index,
                'name_en' => 'Synthetic food '.$faker->word(),
                'food_group_id' => $groupId,
                'description' => 'Fabricated test food; not a real food composition.',
                'data_release_id' => $releaseId,
                'is_active' => true,
            ]);
        }
        $foodIds = array_map(fn (FixtureRecord $food): int => (int) $food->getKey(), $foods);

        $energyNutrient = $this->create('nutrients', 'nutrient_id', fn ($faker): array => [
            'nutrient_code' => 'DEV_SYNTHETIC_ENERGY',
            'name_ar' => 'عنصر طاقة اصطناعي',
            'name_en' => 'Synthetic energy nutrient',
            'nutrient_group' => 'energy',
            'unit_id' => (int) $units['energy']->getKey(),
            'description' => 'Fabricated test nutrient; not a factual composition.',
            'is_active' => true,
        ]);
        $proteinNutrient = $this->create('nutrients', 'nutrient_id', fn ($faker): array => [
            'nutrient_code' => 'DEV_SYNTHETIC_PROTEIN',
            'name_ar' => 'عنصر بروتين اصطناعي',
            'name_en' => 'Synthetic protein nutrient',
            'nutrient_group' => 'protein',
            'unit_id' => (int) $units['mass']->getKey(),
            'description' => 'Fabricated test nutrient; not a factual composition.',
            'is_active' => true,
        ]);
        $nutrients = [
            ['model' => $energyNutrient, 'unit' => $units['energy']],
            ['model' => $proteinNutrient, 'unit' => $units['mass']],
        ];

        foreach ($foods as $food) {
            foreach ($nutrients as $nutrient) {
                $this->create('food_nutrient_values', 'food_nutrient_value_id', fn ($faker): array => [
                    'food_item_id' => (int) $food->getKey(),
                    'nutrient_id' => (int) $nutrient['model']->getKey(),
                    'food_state' => 'raw',
                    'nutrient_amount' => $faker->randomFloat(5, 0, 100),
                    'basis_g' => 100,
                    'data_release_id' => $releaseId,
                    'quality_note' => 'Fabricated random test value; not factual.',
                ]);
            }

            $this->create('food_portions', 'food_portion_id', fn ($faker): array => [
                'food_item_id' => (int) $food->getKey(),
                'unit_id' => (int) $units['mass']->getKey(),
                'portion_label_ar' => 'حصة اصطناعية',
                'portion_label_en' => 'Synthetic portion',
                'portion_quantity' => 100,
                'food_state' => 'raw',
                'grams_equivalent' => 100,
                'data_release_id' => $releaseId,
                'is_default' => true,
            ]);
        }

        $dish = $this->create('dishes', 'dish_id', fn ($faker): array => [
            'dish_code' => 'DEV_SYNTHETIC_DISH',
            'name_ar' => 'طبق اصطناعي',
            'name_en' => 'Synthetic dish',
            'description' => 'Fabricated test dish; not a real recipe recommendation.',
            'is_active' => true,
        ]);
        $dishId = (int) $dish->getKey();

        $recipe = $this->create('recipes', 'recipe_id', fn ($faker): array => [
            'dish_id' => $dishId,
            'recipe_title_ar' => 'وصفة اصطناعية',
            'recipe_title_en' => 'Synthetic recipe',
            'version_no' => 1,
            'yield_servings' => 2,
            'yield_weight_g' => 100,
            'preparation_text' => 'Fabricated test fixture; not cooking guidance.',
            'data_release_id' => $releaseId,
            'approval_status' => 'draft',
            'is_active' => true,
        ]);
        $recipeId = (int) $recipe->getKey();

        foreach ($foodIds as $index => $foodId) {
            $weight = 40 + $index * 10;

            $this->create('recipe_ingredients', 'recipe_ingredient_id', fn ($faker): array => [
                'recipe_id' => $recipeId,
                'sequence_no' => $index + 1,
                'food_item_id' => $foodId,
                'quantity' => $weight,
                'unit_id' => (int) $units['mass']->getKey(),
                'weight_g' => $weight,
                'food_state' => 'raw',
                'preparation_note' => 'Synthetic test ingredient.',
            ]);
        }

        $this->create('data_audit_events', 'audit_event_id', fn ($faker): array => [
            'event_type' => 'import',
            'data_release_id' => $releaseId,
            'actor_user_id' => $userIds[1],
            'entity_type' => 'data_releases',
            'entity_id' => $releaseId,
            'comments' => 'Synthetic fixture import event.',
        ]);

        $this->create('food_allergens', 'food_allergen_id', fn ($faker): array => [
            'food_item_id' => $foodIds[0],
            'allergen_id' => $allergenId,
            'presence_type' => 'may_contain',
            'data_release_id' => $releaseId,
            'notes' => 'Synthetic test relationship only.',
        ]);

        $this->create('user_food_preferences', 'user_food_preference_id', fn ($faker): array => [
            'user_id' => $userIds[0],
            'food_item_id' => $foodIds[1],
            'dish_id' => null,
            'preference_type' => 'like',
            'notes' => 'Synthetic preference fixture.',
        ]);
        $this->create('user_food_preferences', 'user_food_preference_id', fn ($faker): array => [
            'user_id' => $userIds[1],
            'food_item_id' => null,
            'dish_id' => $dishId,
            'preference_type' => 'avoid',
            'notes' => 'Synthetic preference fixture.',
        ]);

        $this->create('user_health_conditions', 'user_condition_id', fn ($faker): array => [
            'user_id' => $userIds[0],
            'health_condition_id' => $metabolicConditionId,
            'condition_category' => 'metabolic',
            'allergen_id' => null,
            'disease_stage_id' => $stageId,
            'condition_status' => 'current',
            'diagnosed_on' => now()->subMonths(3)->format('Y-m-d'),
            'resolved_on' => null,
            'severity' => 'mild',
            'notes' => 'Synthetic condition fixture; not a diagnosis.',
            'recorded_by' => $userIds[1],
        ]);
        $this->create('user_health_conditions', 'user_condition_id', fn ($faker): array => [
            'user_id' => $userIds[0],
            'health_condition_id' => $allergyConditionId,
            'condition_category' => 'allergy',
            'allergen_id' => $allergenId,
            'disease_stage_id' => null,
            'condition_status' => 'suspected',
            'diagnosed_on' => null,
            'resolved_on' => null,
            'severity' => 'mild',
            'notes' => 'Synthetic allergy fixture; not a diagnosis.',
            'recorded_by' => $userIds[1],
        ]);

        $plan = $this->create('nutrition_plans', 'nutrition_plan_id', fn ($faker): array => [
            'user_id' => $userIds[0],
            'plan_name' => 'SYNTHETIC DEVELOPMENT PLAN',
            'plan_objective' => 'balanced',
            'plan_status' => 'active',
            'start_date' => now()->format('Y-m-d'),
            'end_date' => now()->addDays(6)->format('Y-m-d'),
            'algorithm_version' => 'DEV_SYNTHETIC_ONLY',
            'notes' => 'Fabricated development plan; not for use or clinical guidance.',
        ]);
        $planId = (int) $plan->getKey();

        $meals = [];
        foreach (['breakfast', 'dinner'] as $index => $mealType) {
            $meals[] = $this->create('plan_meals', 'plan_meal_id', fn ($faker): array => [
                'nutrition_plan_id' => $planId,
                'scheduled_date' => now()->addDays($index)->format('Y-m-d'),
                'meal_type' => $mealType,
                'sequence_no' => 1,
                'target_energy_kcal' => $faker->randomFloat(3, 100, 800),
                'user_notes' => 'Synthetic test meal.',
            ]);
        }

        $plannedNutrients = json_encode([
            'DEV_SYNTHETIC_ENERGY' => random_int(100, 800),
            'DEV_SYNTHETIC_PROTEIN' => random_int(1, 50),
        ], JSON_THROW_ON_ERROR);

        $this->create('plan_meal_items', 'plan_meal_item_id', fn ($faker): array => [
            'plan_meal_id' => (int) $meals[0]->getKey(),
            'food_item_id' => $foodIds[0],
            'recipe_id' => null,
            'planned_quantity' => 100,
            'unit_id' => (int) $units['mass']->getKey(),
            'planned_weight_g' => 100,
            'planned_energy_kcal' => random_int(100, 800),
            'planned_nutrients' => $plannedNutrients,
            'actual_food_item_id' => $foodIds[0],
            'actual_recipe_id' => null,
            'actual_quantity' => 100,
            'actual_unit_id' => (int) $units['mass']->getKey(),
            'actual_weight_g' => 100,
            'consumption_status' => 'consumed',
            'consumed_at' => now()->format('Y-m-d H:i:s'),
            'user_note' => 'Synthetic tracking fixture.',
        ]);
        $this->create('plan_meal_items', 'plan_meal_item_id', fn ($faker): array => [
            'plan_meal_id' => (int) $meals[1]->getKey(),
            'food_item_id' => null,
            'recipe_id' => $recipeId,
            'planned_quantity' => 1,
            'unit_id' => (int) $units['count']->getKey(),
            'planned_weight_g' => 100,
            'planned_energy_kcal' => random_int(100, 800),
            'planned_nutrients' => $plannedNutrients,
            'actual_food_item_id' => null,
            'actual_recipe_id' => $recipeId,
            'actual_quantity' => 0.5,
            'actual_unit_id' => (int) $units['count']->getKey(),
            'actual_weight_g' => 50,
            'consumption_status' => 'partial',
            'consumed_at' => now()->format('Y-m-d H:i:s'),
            'user_note' => 'Synthetic tracking fixture.',
        ]);

        $nutrientCriterion = $this->create('nutrient_criteria', 'nutrient_criterion_id', fn ($faker): array => [
            'data_release_id' => $releaseId,
            'criterion_code' => 'DEV_SYNTHETIC_NUTRIENT_CRITERION',
            'nutrient_id' => (int) $energyNutrient->getKey(),
            'intake_reference_type' => 'other',
            'target_value' => random_int(1000, 2500),
            'unit_id' => (int) $units['energy']->getKey(),
            'value_basis' => 'per_day',
            'conditions_match' => 'all',
            'applicability_conditions' => json_encode([[
                'attribute' => 'health_indicator',
                'code' => 'DEV_SYNTHETIC_NUMERIC',
                'operator' => 'gte',
                'value' => random_int(10, 90),
                'unit_code' => 'DEV_SYNTHETIC_OTHER',
            ]], JSON_THROW_ON_ERROR),
            'rationale' => 'Synthetic test criterion only; not evidence or guidance.',
            'source_location' => 'SYNTHETIC_FIXTURE_ONLY',
            'evidence_grade' => 'low',
            'review_status' => 'draft',
        ]);
        $indicatorCriterion = $this->create('indicator_criteria', 'indicator_criterion_id', fn ($faker): array => [
            'data_release_id' => $releaseId,
            'criterion_code' => 'DEV_SYNTHETIC_INDICATOR_CRITERION',
            'health_condition_id' => $metabolicConditionId,
            'health_indicator_id' => $numericIndicatorId,
            'value_kind' => 'numeric',
            'indicator_purpose' => 'monitoring',
            'value_min' => 10,
            'min_inclusive' => true,
            'value_max' => 90,
            'max_inclusive' => true,
            'unit_id' => (int) $units['other']->getKey(),
            'review_status' => 'draft',
            'evidence_grade' => 'low',
            'rationale' => 'Synthetic test criterion only; not medical guidance.',
            'source_location' => 'SYNTHETIC_FIXTURE_ONLY',
        ]);

        $this->create('plan_applied_criteria', 'plan_applied_criterion_id', fn ($faker): array => [
            'nutrition_plan_id' => $planId,
            'nutrient_criterion_id' => (int) $nutrientCriterion->getKey(),
            'indicator_criterion_id' => null,
            'notes' => 'Synthetic applied criterion fixture.',
        ]);
        $this->create('plan_applied_criteria', 'plan_applied_criterion_id', fn ($faker): array => [
            'nutrition_plan_id' => $planId,
            'nutrient_criterion_id' => null,
            'indicator_criterion_id' => (int) $indicatorCriterion->getKey(),
            'notes' => 'Synthetic applied criterion fixture.',
        ]);
    }

    /**
     * @param  Closure(Generator): array<string, mixed>  $attributes
     */
    private function create(
        string $table,
        string $primaryKey,
        Closure $attributes,
        bool $incrementing = true,
    ): FixtureRecord {
        return (new SyntheticFixtureFactory($table, $primaryKey, $attributes, $incrementing))->create();
    }

    private function assertExistingFixture(): void
    {
        $sourceIds = DB::table('data_sources')
            ->where('source_code', self::SOURCE_CODE)
            ->pluck('data_source_id')
            ->all();
        $userIds = DB::table('app_users')->whereIn('email', self::USERS)->pluck('user_id')->all();
        $releaseIds = DB::table('data_releases')->whereIn('data_source_id', $sourceIds)
            ->pluck('data_release_id')->all();
        $foodIds = DB::table('food_items')->whereIn('data_release_id', $releaseIds)
            ->where('food_code', 'like', 'DEV_SYNTHETIC_FOOD_%')->pluck('food_item_id')->all();
        $planIds = DB::table('nutrition_plans')->whereIn('user_id', $userIds)
            ->where('plan_name', 'SYNTHETIC DEVELOPMENT PLAN')->pluck('nutrition_plan_id')->all();
        $mealIds = DB::table('plan_meals')->whereIn('nutrition_plan_id', $planIds)
            ->pluck('plan_meal_id')->all();
        $recipeIds = DB::table('recipes')->whereIn('data_release_id', $releaseIds)
            ->pluck('recipe_id')->all();
        $conditions = ['DEV_SYNTHETIC_METABOLIC', 'DEV_SYNTHETIC_ALLERGY'];
        $indicators = ['DEV_SYNTHETIC_NUMERIC', 'DEV_SYNTHETIC_TEXT'];
        $nutrients = ['DEV_SYNTHETIC_ENERGY', 'DEV_SYNTHETIC_PROTEIN'];

        if (count($sourceIds) !== 1 || count($userIds) !== count(self::USERS) || count($releaseIds) !== 1) {
            throw new RuntimeException('Synthetic fixture marker records are incomplete or duplicated.');
        }

        $actualCounts = [
            'app_users' => DB::table('app_users')->whereIn('user_id', $userIds)->count(),
            'measurement_units' => DB::table('measurement_units')->whereIn('unit_code', [
                'DEV_SYNTHETIC_GRAM', 'DEV_SYNTHETIC_KCAL', 'DEV_SYNTHETIC_SERVING', 'DEV_SYNTHETIC_OTHER',
            ])->count(),
            'data_sources' => count($sourceIds),
            'data_releases' => count($releaseIds),
            'nutrition_profiles' => DB::table('nutrition_profiles')->whereIn('user_id', $userIds)->count(),
            'health_conditions' => DB::table('health_conditions')->whereIn('condition_code', $conditions)->count(),
            'allergens' => DB::table('allergens')->where('allergen_code', 'DEV_SYNTHETIC_ALLERGEN')->count(),
            'user_health_conditions' => DB::table('user_health_conditions')->whereIn('user_id', $userIds)->count(),
            'health_indicators' => DB::table('health_indicators')->whereIn('indicator_code', $indicators)->count(),
            'health_observations' => DB::table('health_observations')->whereIn('user_id', $userIds)->count(),
            'food_groups' => DB::table('food_groups')->where('group_code', 'DEV_SYNTHETIC_GROUP')->count(),
            'food_items' => count($foodIds),
            'nutrients' => DB::table('nutrients')->whereIn('nutrient_code', $nutrients)->count(),
            'food_nutrient_values' => DB::table('food_nutrient_values')->whereIn('food_item_id', $foodIds)->count(),
            'food_portions' => DB::table('food_portions')->whereIn('food_item_id', $foodIds)->count(),
            'dishes' => DB::table('dishes')->where('dish_code', 'DEV_SYNTHETIC_DISH')->count(),
            'recipes' => count($recipeIds),
            'recipe_ingredients' => DB::table('recipe_ingredients')->whereIn('recipe_id', $recipeIds)->count(),
            'data_audit_events' => DB::table('data_audit_events')->whereIn('data_release_id', $releaseIds)->count(),
            'food_allergens' => DB::table('food_allergens')->whereIn('food_item_id', $foodIds)->count(),
            'user_food_preferences' => DB::table('user_food_preferences')->whereIn('user_id', $userIds)->count(),
            'disease_stages' => DB::table('disease_stages')->whereIn('data_source_id', $sourceIds)->count(),
            'nutrition_plans' => count($planIds),
            'plan_meals' => count($mealIds),
            'plan_meal_items' => DB::table('plan_meal_items')->whereIn('plan_meal_id', $mealIds)->count(),
            'nutrient_criteria' => DB::table('nutrient_criteria')->whereIn('data_release_id', $releaseIds)->count(),
            'indicator_criteria' => DB::table('indicator_criteria')->whereIn('data_release_id', $releaseIds)->count(),
            'plan_applied_criteria' => DB::table('plan_applied_criteria')->whereIn('nutrition_plan_id', $planIds)->count(),
        ];

        foreach (self::EXPECTED_COUNTS as $table => $expected) {
            if ($actualCounts[$table] !== $expected) {
                throw new RuntimeException(
                    "Expected {$expected} synthetic fixture rows in {$table}; found {$actualCounts[$table]}.",
                );
            }
        }
    }
}
