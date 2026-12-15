<?php

namespace Database\Seeders\Temporary;

use Closure;
use Database\Factories\TemporaryTableFactory;
use Faker\Generator;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use RuntimeException;

final class TemporaryRandomDataSeeder extends Seeder
{
    public const SOURCE_CODE = 'DEV_RANDOM_FIXTURE_V1';

    public const USER_EMAILS = [
        'dev-user-01@fixture.invalid',
        'dev-user-02@fixture.invalid',
    ];

    private const TABLES = [
        'app_users',
        'measurement_units',
        'data_sources',
        'data_releases',
        'nutrition_profiles',
        'health_conditions',
        'allergens',
        'user_health_conditions',
        'health_indicators',
        'health_observations',
        'food_groups',
        'food_items',
        'nutrients',
        'food_nutrient_values',
        'food_portions',
        'dishes',
        'recipes',
        'recipe_ingredients',
        'data_audit_events',
        'food_allergens',
        'user_food_preferences',
        'disease_stages',
        'nutrition_plans',
        'plan_meals',
        'plan_meal_items',
        'nutrient_criteria',
        'indicator_criteria',
        'plan_applied_criteria',
    ];

    public function run(): void
    {
        TemporaryFixtureGuard::assertSafeDatabase();

        if (DB::table('data_sources')->where('source_code', self::SOURCE_CODE)->exists()) {
            $counts = $this->assertPopulated();
            $this->command?->warn('Synthetic fixture already exists; no duplicate rows were created.');
            $this->reportCounts($counts);

            return;
        }

        $counts = DB::transaction(function (): array {
            $this->seedFixture();

            return $this->assertPopulated();
        });

        $this->reportCounts($counts);
    }

    private function seedFixture(): void
    {
        $users = [];

        foreach (self::USER_EMAILS as $index => $email) {
            $users[] = $this->create('app_users', 'user_id', function ($faker) use ($email, $index): array {
                return [
                    'full_name' => 'SYNTHETIC '.$faker->name(),
                    'email' => $email,
                    'password_hash' => Hash::make(Str::random(40)),
                    'account_role' => $index === 0 ? 'member' : 'reviewer',
                    'account_status' => 'active',
                ];
            });
        }

        $userIds = array_map(fn (TemporaryRecord $user): int => (int) $user->getKey(), $users);

        $units = [
            'mass' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_RANDOM_GRAM',
                'name_ar' => 'وحدة اختبار اصطناعية للكتلة',
                'name_en' => 'Synthetic test gram',
                'symbol' => 'dev-g',
                'dimension' => 'mass',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_RANDOM_GRAM',
                'is_active' => true,
            ]),
            'energy' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_RANDOM_KCAL',
                'name_ar' => 'وحدة اختبار اصطناعية للطاقة',
                'name_en' => 'Synthetic test kilocalorie',
                'symbol' => 'dev-kcal',
                'dimension' => 'energy',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_RANDOM_KCAL',
                'is_active' => true,
            ]),
            'count' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_RANDOM_SERVING',
                'name_ar' => 'وحدة اختبار اصطناعية للعدد',
                'name_en' => 'Synthetic test serving',
                'symbol' => 'dev-serving',
                'dimension' => 'count',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_RANDOM_SERVING',
                'is_active' => true,
            ]),
            'other' => $this->create('measurement_units', 'unit_id', fn ($faker): array => [
                'unit_code' => 'DEV_RANDOM_OTHER',
                'name_ar' => 'وحدة اختبار اصطناعية',
                'name_en' => 'Synthetic test unit',
                'symbol' => 'dev-u',
                'dimension' => 'other',
                'factor_to_base' => 1,
                'base_unit_code' => 'DEV_RANDOM_OTHER',
                'is_active' => true,
            ]),
        ];

        $source = $this->create('data_sources', 'data_source_id', function ($faker): array {
            return [
                'source_code' => self::SOURCE_CODE,
                'source_name' => 'SYNTHETIC DEVELOPMENT FIXTURE - NOT A REAL SOURCE',
                'publisher' => 'Local development fixture generator',
                'publisher_type' => 'internal',
                'description' => 'Random development-only values; not real nutrition data or clinical guidance.',
                'source_type' => 'food_database',
                'publication_year' => (int) now()->format('Y'),
                'citation_text' => 'Generated fixture; not a citation.',
                'license_note' => 'Synthetic test data; not for production or clinical use.',
            ];
        });
        $sourceId = (int) $source->getKey();

        $release = $this->create('data_releases', 'data_release_id', fn ($faker): array => [
            'data_source_id' => $sourceId,
            'version_label' => 'DEV_RANDOM_FIXTURE_V1',
            'release_status' => 'draft',
            'notes' => 'Synthetic test values only. Never publish or use as nutritional guidance.',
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

        $metabolicCondition = $this->create('health_conditions', 'health_condition_id', function ($faker): array {
            return [
                'condition_code' => 'DEV_RANDOM_CONDITION_METABOLIC',
                'name_ar' => 'حالة اختبار أيضية اصطناعية',
                'name_en' => 'Synthetic test metabolic condition',
                'condition_category' => 'metabolic',
                'description' => 'Synthetic category fixture; not a diagnosis.',
                'is_active' => true,
            ];
        });
        $allergyCondition = $this->create('health_conditions', 'health_condition_id', fn ($faker): array => [
            'condition_code' => 'DEV_RANDOM_CONDITION_ALLERGY',
            'name_ar' => 'حساسية اختبار اصطناعية',
            'name_en' => 'Synthetic test allergy',
            'condition_category' => 'allergy',
            'description' => 'Synthetic category fixture; not a diagnosis.',
            'is_active' => true,
        ]);
        $metabolicConditionId = (int) $metabolicCondition->getKey();
        $allergyConditionId = (int) $allergyCondition->getKey();

        $allergen = $this->create('allergens', 'allergen_id', fn ($faker): array => [
            'allergen_code' => 'DEV_RANDOM_ALLERGEN',
            'name_ar' => 'مسبب حساسية اختباري اصطناعي',
            'name_en' => 'Synthetic test allergen',
            'description' => 'Synthetic fixture only; not a real allergen.',
            'is_active' => true,
        ]);
        $allergenId = (int) $allergen->getKey();

        $stage = $this->create('disease_stages', 'disease_stage_id', fn ($faker): array => [
            'health_condition_id' => $metabolicConditionId,
            'classification_system' => 'dev_random',
            'stage_code' => 'S1',
            'name_ar' => 'مرحلة اختبار اصطناعية',
            'name_en' => 'Synthetic test stage',
            'stage_definition_notes' => 'Fixture-only stage; no clinical meaning.',
            'display_order' => 1,
            'data_source_id' => $sourceId,
        ]);
        $stageId = (int) $stage->getKey();

        $numericIndicator = $this->create('health_indicators', 'health_indicator_id', fn ($faker): array => [
            'indicator_code' => 'DEV_RANDOM_NUMERIC',
            'name_ar' => 'مؤشر رقمي اختباري اصطناعي',
            'name_en' => 'Synthetic test numeric indicator',
            'indicator_type' => 'other',
            'default_unit_id' => (int) $units['other']->getKey(),
            'value_kind' => 'numeric',
            'description' => 'Synthetic indicator; no medical meaning.',
            'is_active' => true,
        ]);
        $textIndicator = $this->create('health_indicators', 'health_indicator_id', fn ($faker): array => [
            'indicator_code' => 'DEV_RANDOM_TEXT',
            'name_ar' => 'مؤشر نصي اختباري اصطناعي',
            'name_en' => 'Synthetic test text indicator',
            'indicator_type' => 'other',
            'default_unit_id' => null,
            'value_kind' => 'text',
            'description' => 'Synthetic indicator; no medical meaning.',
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
            'group_code' => 'DEV_RANDOM_GROUP',
            'name_ar' => 'مجموعة طعام اختبارية اصطناعية',
            'name_en' => 'Synthetic test food group',
            'description' => 'Synthetic fixture only.',
            'display_order' => 1,
            'is_active' => true,
        ]);
        $groupId = (int) $group->getKey();

        $foods = [];
        foreach ([1, 2] as $index) {
            $foods[] = $this->create('food_items', 'food_item_id', fn ($faker): array => [
                'food_code' => 'DEV_RANDOM_FOOD_'.$index,
                'name_ar' => 'طعام اختباري اصطناعي '.$index,
                'name_en' => 'Synthetic test food '.$faker->word(),
                'food_group_id' => $groupId,
                'description' => 'Synthetic food fixture; not a real food composition.',
                'data_release_id' => $releaseId,
                'is_active' => true,
            ]);
        }
        $foodIds = array_map(fn (TemporaryRecord $food): int => (int) $food->getKey(), $foods);

        $energyNutrient = $this->create('nutrients', 'nutrient_id', fn ($faker): array => [
            'nutrient_code' => 'DEV_RANDOM_ENERGY',
            'name_ar' => 'عنصر طاقة اختباري اصطناعي',
            'name_en' => 'Synthetic test energy',
            'nutrient_group' => 'energy',
            'unit_id' => (int) $units['energy']->getKey(),
            'description' => 'Synthetic nutrient fixture; not a factual value.',
            'is_active' => true,
        ]);
        $proteinNutrient = $this->create('nutrients', 'nutrient_id', fn ($faker): array => [
            'nutrient_code' => 'DEV_RANDOM_PROTEIN',
            'name_ar' => 'عنصر بروتين اختباري اصطناعي',
            'name_en' => 'Synthetic test protein',
            'nutrient_group' => 'protein',
            'unit_id' => (int) $units['mass']->getKey(),
            'description' => 'Synthetic nutrient fixture; not a factual value.',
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
                    'quality_note' => 'Synthetic random test value; not factual.',
                ]);
            }

            $this->create('food_portions', 'food_portion_id', fn ($faker): array => [
                'food_item_id' => (int) $food->getKey(),
                'unit_id' => (int) $units['mass']->getKey(),
                'portion_label_ar' => 'حصة اختبار اصطناعية',
                'portion_label_en' => 'Synthetic test portion',
                'portion_quantity' => 100,
                'food_state' => 'raw',
                'grams_equivalent' => 100,
                'data_release_id' => $releaseId,
                'is_default' => true,
            ]);
        }

        $dish = $this->create('dishes', 'dish_id', fn ($faker): array => [
            'dish_code' => 'DEV_RANDOM_DISH',
            'name_ar' => 'طبق اختباري اصطناعي',
            'name_en' => 'Synthetic test dish',
            'description' => 'Synthetic fixture only; not a recipe recommendation.',
            'is_active' => true,
        ]);
        $dishId = (int) $dish->getKey();
        $recipe = $this->create('recipes', 'recipe_id', fn ($faker): array => [
            'dish_id' => $dishId,
            'recipe_title_ar' => 'وصفة اختبار اصطناعية',
            'recipe_title_en' => 'Synthetic test recipe',
            'version_no' => 1,
            'yield_servings' => 2,
            'yield_weight_g' => 100,
            'preparation_text' => 'Synthetic fixture; not cooking guidance.',
            'data_release_id' => $releaseId,
            'approval_status' => 'draft',
            'is_active' => true,
        ]);
        $recipeId = (int) $recipe->getKey();

        foreach ($foodIds as $index => $foodId) {
            $this->create('recipe_ingredients', 'recipe_ingredient_id', fn ($faker): array => [
                'recipe_id' => $recipeId,
                'sequence_no' => $index + 1,
                'food_item_id' => $foodId,
                'quantity' => 40 + $index * 10,
                'unit_id' => (int) $units['mass']->getKey(),
                'weight_g' => 40 + $index * 10,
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
            'plan_name' => 'SYNTHETIC TEST PLAN',
            'plan_objective' => 'balanced',
            'plan_status' => 'active',
            'start_date' => now()->format('Y-m-d'),
            'end_date' => now()->addDays(6)->format('Y-m-d'),
            'algorithm_version' => 'DEV_FIXTURE_ONLY',
            'notes' => 'Synthetic development plan; not for use or clinical guidance.',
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

        $energyCode = 'DEV_RANDOM_ENERGY';
        $proteinCode = 'DEV_RANDOM_PROTEIN';
        $plannedNutrients = json_encode([
            $energyCode => random_int(100, 800),
            $proteinCode => random_int(1, 50),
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
            'criterion_code' => 'DEV_RANDOM_NUTRIENT_CRITERION',
            'nutrient_id' => (int) $energyNutrient->getKey(),
            'health_condition_id' => null,
            'disease_stage_id' => null,
            'intake_reference_type' => 'other',
            'relationship_type' => null,
            'recommendation_text' => null,
            'value_min' => null,
            'target_value' => random_int(1000, 2500),
            'value_max' => null,
            'upper_limit_value' => null,
            'unit_id' => (int) $units['energy']->getKey(),
            'value_basis' => 'per_day',
            'conditions_match' => 'all',
            'applicability_conditions' => json_encode([[
                'attribute' => 'health_indicator',
                'code' => 'DEV_RANDOM_NUMERIC',
                'operator' => 'gte',
                'value' => random_int(10, 90),
                'unit_code' => 'DEV_RANDOM_OTHER',
            ]], JSON_THROW_ON_ERROR),
            'rationale' => 'Synthetic test criterion only; not evidence or guidance.',
            'source_location' => 'SYNTHETIC_FIXTURE_ONLY',
            'evidence_grade' => 'low',
            'review_status' => 'draft',
        ]);
        $indicatorCriterion = $this->create('indicator_criteria', 'indicator_criterion_id', fn ($faker): array => [
            'data_release_id' => $releaseId,
            'criterion_code' => 'DEV_RANDOM_INDICATOR_CRITERION',
            'health_condition_id' => $metabolicConditionId,
            'disease_stage_id' => null,
            'health_indicator_id' => $numericIndicatorId,
            'value_kind' => 'numeric',
            'indicator_purpose' => 'monitoring',
            'value_min' => 10,
            'min_inclusive' => true,
            'value_max' => 90,
            'max_inclusive' => true,
            'expected_text' => null,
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
    ): TemporaryRecord {
        return (new TemporaryTableFactory($table, $primaryKey, $attributes, $incrementing))->create();
    }

    /**
     * @return array<string, int>
     */
    private function assertPopulated(): array
    {
        $counts = [];

        foreach (self::TABLES as $table) {
            $counts[$table] = DB::table($table)->count();

            if ($counts[$table] === 0) {
                throw new RuntimeException("Synthetic fixture did not populate {$table}.");
            }
        }

        return $counts;
    }

    /**
     * @param  array<string, int>  $counts
     */
    private function reportCounts(array $counts): void
    {
        $this->command?->info('Synthetic fixture row counts: '.json_encode($counts, JSON_THROW_ON_ERROR));
    }
}
