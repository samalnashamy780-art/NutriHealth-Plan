<?php

namespace Database\Seeders\Temporary;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use RuntimeException;

final class TemporaryRandomDataCleanupSeeder extends Seeder
{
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

        // The base-unit FK is self-referencing; disable checks only for this isolated cleanup.
        DB::statement('SET FOREIGN_KEY_CHECKS = 0');

        try {
            DB::transaction(function (): void {
                $sourceIds = DB::table('data_sources')
                    ->where('source_code', TemporaryRandomDataSeeder::SOURCE_CODE)
                    ->pluck('data_source_id')
                    ->all();
                $releaseIds = $this->ids('data_releases', 'data_source_id', $sourceIds);
                $userIds = DB::table('app_users')
                    ->whereIn('email', TemporaryRandomDataSeeder::USER_EMAILS)
                    ->pluck('user_id')
                    ->all();
                $foodIds = DB::table('food_items')
                    ->where('food_code', 'like', 'DEV_RANDOM_FOOD_%')
                    ->pluck('food_item_id')
                    ->all();
                $recipeIds = $this->ids('recipes', 'data_release_id', $releaseIds);
                $dishIds = DB::table('dishes')->where('dish_code', 'DEV_RANDOM_DISH')->pluck('dish_id')->all();
                $groupIds = DB::table('food_groups')->where('group_code', 'DEV_RANDOM_GROUP')->pluck('food_group_id')->all();
                $conditionIds = DB::table('health_conditions')
                    ->whereIn('condition_code', ['DEV_RANDOM_CONDITION_METABOLIC', 'DEV_RANDOM_CONDITION_ALLERGY'])
                    ->pluck('health_condition_id')
                    ->all();
                $allergenIds = DB::table('allergens')
                    ->where('allergen_code', 'DEV_RANDOM_ALLERGEN')
                    ->pluck('allergen_id')
                    ->all();
                $indicatorIds = DB::table('health_indicators')
                    ->whereIn('indicator_code', ['DEV_RANDOM_NUMERIC', 'DEV_RANDOM_TEXT'])
                    ->pluck('health_indicator_id')
                    ->all();
                $nutrientIds = DB::table('nutrients')
                    ->whereIn('nutrient_code', ['DEV_RANDOM_ENERGY', 'DEV_RANDOM_PROTEIN'])
                    ->pluck('nutrient_id')
                    ->all();
                $planIds = $this->ids('nutrition_plans', 'user_id', $userIds);
                $mealIds = $this->ids('plan_meals', 'nutrition_plan_id', $planIds);

                $this->deleteIn('plan_applied_criteria', 'nutrition_plan_id', $planIds);
                $this->deleteIn('plan_meal_items', 'plan_meal_id', $mealIds);
                $this->deleteIn('plan_meals', 'nutrition_plan_id', $planIds);
                $this->deleteIn('nutrition_plans', 'nutrition_plan_id', $planIds);
                $this->deleteIn('user_food_preferences', 'user_id', $userIds);
                $this->deleteIn('health_observations', 'user_id', $userIds);
                $this->deleteIn('user_health_conditions', 'user_id', $userIds);
                $this->deleteIn('user_health_conditions', 'health_condition_id', $conditionIds);
                $this->deleteIn('nutrition_profiles', 'user_id', $userIds);
                $this->deleteIn('data_audit_events', 'data_release_id', $releaseIds);
                $this->deleteIn('data_audit_events', 'actor_user_id', $userIds);
                $this->deleteIn('recipe_ingredients', 'recipe_id', $recipeIds);
                $this->deleteIn('food_nutrient_values', 'food_item_id', $foodIds);
                $this->deleteIn('food_portions', 'food_item_id', $foodIds);
                $this->deleteIn('food_allergens', 'food_item_id', $foodIds);
                $this->deleteIn('nutrient_criteria', 'data_release_id', $releaseIds);
                $this->deleteIn('indicator_criteria', 'data_release_id', $releaseIds);
                $this->deleteIn('disease_stages', 'data_source_id', $sourceIds);
                $this->deleteIn('food_items', 'food_item_id', $foodIds);
                $this->deleteIn('recipes', 'recipe_id', $recipeIds);
                $this->deleteIn('dishes', 'dish_id', $dishIds);
                $this->deleteIn('food_groups', 'food_group_id', $groupIds);
                $this->deleteIn('health_indicators', 'health_indicator_id', $indicatorIds);
                $this->deleteIn('nutrients', 'nutrient_id', $nutrientIds);
                $this->deleteIn('allergens', 'allergen_id', $allergenIds);
                $this->deleteIn('health_conditions', 'health_condition_id', $conditionIds);
                $this->deleteIn('data_releases', 'data_release_id', $releaseIds);
                $this->deleteIn('data_sources', 'data_source_id', $sourceIds);
                $this->deleteIn('measurement_units', 'unit_code', [
                    'DEV_RANDOM_GRAM',
                    'DEV_RANDOM_KCAL',
                    'DEV_RANDOM_SERVING',
                    'DEV_RANDOM_OTHER',
                ]);
                $this->deleteIn('app_users', 'user_id', $userIds);

                $remaining = [];

                foreach (self::TABLES as $table) {
                    $count = DB::table($table)->count();

                    if ($count !== 0) {
                        $remaining[$table] = $count;
                    }
                }

                if ($remaining !== []) {
                    throw new RuntimeException(
                        'Temporary cleanup left rows in the isolated test database: '.json_encode($remaining),
                    );
                }
            });
        } finally {
            DB::statement('SET FOREIGN_KEY_CHECKS = 1');
        }

        if ((int) DB::scalar('SELECT @@FOREIGN_KEY_CHECKS') !== 1) {
            throw new RuntimeException('Foreign-key checks were not restored after temporary cleanup.');
        }

        $this->command?->info('Temporary fixture rows were removed; all 28 domain tables are empty.');
    }

    /**
     * @param  list<int|string>  $parentIds
     * @return list<int|string>
     */
    private function ids(string $table, string $foreignKey, array $parentIds): array
    {
        if ($parentIds === []) {
            return [];
        }

        return DB::table($table)->whereIn($foreignKey, $parentIds)->pluck($this->primaryKey($table))->all();
    }

    /**
     * @param  list<int|string>  $ids
     */
    private function deleteIn(string $table, string $column, array $ids): void
    {
        if ($ids !== []) {
            DB::table($table)->whereIn($column, $ids)->delete();
        }
    }

    private function primaryKey(string $table): string
    {
        return match ($table) {
            'data_releases' => 'data_release_id',
            'recipes' => 'recipe_id',
            'nutrition_plans' => 'nutrition_plan_id',
            'plan_meals' => 'plan_meal_id',
            default => throw new RuntimeException("Unexpected cleanup lookup table: {$table}"),
        };
    }
}
