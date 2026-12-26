<?php

use App\Http\Controllers\Api\AllergenController;
use App\Http\Controllers\Api\DishController;
use App\Http\Controllers\Api\FoodAllergenController;
use App\Http\Controllers\Api\FoodGroupController;
use App\Http\Controllers\Api\FoodItemController;
use App\Http\Controllers\Api\FoodNutrientValueController;
use App\Http\Controllers\Api\FoodPortionController;
use App\Http\Controllers\Api\MeasurementUnitController;
use App\Http\Controllers\Api\NutrientController;
use Illuminate\Support\Facades\Route;

$readRoles = implode(',', config('roles.measurement_units.read'));
$writeRoles = implode(',', config('roles.measurement_units.write'));
$importRoles = implode(',', config('roles.measurement_units.import'));

Route::get('reference/measurement-units', [MeasurementUnitController::class, 'index'])
    ->middleware("role:{$readRoles}");
Route::post('reference/measurement-units', [MeasurementUnitController::class, 'store'])
    ->middleware("role:{$writeRoles}");
Route::post('reference/measurement-units/import', [MeasurementUnitController::class, 'import'])
    ->middleware("role:{$importRoles}");
Route::patch('reference/measurement-units/{unit_id}', [MeasurementUnitController::class, 'update'])
    ->middleware("role:{$writeRoles}");

$foodGroupReadRoles = implode(',', config('roles.food_groups.read'));
$foodGroupWriteRoles = implode(',', config('roles.food_groups.write'));

Route::get('reference/food-groups', [FoodGroupController::class, 'index'])
    ->middleware("role:{$foodGroupReadRoles}");
Route::get('reference/food-groups/{food_group_id}', [FoodGroupController::class, 'show'])
    ->middleware("role:{$foodGroupReadRoles}");
Route::post('reference/food-groups', [FoodGroupController::class, 'store'])
    ->middleware("role:{$foodGroupWriteRoles}");
Route::patch('reference/food-groups/{food_group_id}', [FoodGroupController::class, 'update'])
    ->middleware("role:{$foodGroupWriteRoles}");
Route::delete('reference/food-groups/{food_group_id}', [FoodGroupController::class, 'destroy'])
    ->middleware("role:{$foodGroupWriteRoles}");

$dishReadRoles = implode(',', config('roles.dishes.read'));
$dishWriteRoles = implode(',', config('roles.dishes.write'));

Route::get('reference/dishes', [DishController::class, 'index'])
    ->middleware("role:{$dishReadRoles}");
Route::get('reference/dishes/{dish_id}', [DishController::class, 'show'])
    ->middleware("role:{$dishReadRoles}");
Route::post('reference/dishes', [DishController::class, 'store'])
    ->middleware("role:{$dishWriteRoles}");
Route::patch('reference/dishes/{dish_id}', [DishController::class, 'update'])
    ->middleware("role:{$dishWriteRoles}");
Route::delete('reference/dishes/{dish_id}', [DishController::class, 'destroy'])
    ->middleware("role:{$dishWriteRoles}");

$foodItemReadRoles = implode(',', config('roles.food_items.read'));
$foodItemWriteRoles = implode(',', config('roles.food_items.write'));

Route::get('reference/food-items/lookups', [FoodItemController::class, 'lookups'])
    ->middleware("role:{$foodItemReadRoles}");
Route::get('reference/food-items', [FoodItemController::class, 'index'])
    ->middleware("role:{$foodItemReadRoles}");
Route::get('reference/food-items/{food_item_id}', [FoodItemController::class, 'show'])
    ->middleware("role:{$foodItemReadRoles}");
Route::post('reference/food-items', [FoodItemController::class, 'store'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::patch('reference/food-items/{food_item_id}', [FoodItemController::class, 'update'])
    ->middleware("role:{$foodItemWriteRoles}");

Route::get('reference/food-items/{food_item_id}/portions', [FoodPortionController::class, 'index'])
    ->middleware("role:{$foodItemReadRoles}");
Route::get('reference/food-items/{food_item_id}/portions/{food_portion_id}', [FoodPortionController::class, 'show'])
    ->middleware("role:{$foodItemReadRoles}");
Route::post('reference/food-items/{food_item_id}/portions', [FoodPortionController::class, 'store'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::patch('reference/food-items/{food_item_id}/portions/{food_portion_id}', [FoodPortionController::class, 'update'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::post('reference/food-items/{food_item_id}/portions/{food_portion_id}/default', [FoodPortionController::class, 'setDefault'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::delete('reference/food-items/{food_item_id}/portions/{food_portion_id}', [FoodPortionController::class, 'destroy'])
    ->middleware("role:{$foodItemWriteRoles}");

Route::get('reference/food-items/{food_item_id}/nutrient-values', [FoodNutrientValueController::class, 'index'])
    ->middleware("role:{$foodItemReadRoles}");
Route::get('reference/food-items/{food_item_id}/nutrient-values/{food_nutrient_value_id}', [FoodNutrientValueController::class, 'show'])
    ->middleware("role:{$foodItemReadRoles}");
Route::post('reference/food-items/{food_item_id}/nutrient-values', [FoodNutrientValueController::class, 'store'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::patch('reference/food-items/{food_item_id}/nutrient-values/{food_nutrient_value_id}', [FoodNutrientValueController::class, 'update'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::delete('reference/food-items/{food_item_id}/nutrient-values/{food_nutrient_value_id}', [FoodNutrientValueController::class, 'destroy'])
    ->middleware("role:{$foodItemWriteRoles}");

Route::get('reference/food-items/{food_item_id}/allergens', [FoodAllergenController::class, 'index'])
    ->middleware("role:{$foodItemReadRoles}");
Route::get('reference/food-items/{food_item_id}/allergens/{food_allergen_id}', [FoodAllergenController::class, 'show'])
    ->middleware("role:{$foodItemReadRoles}");
Route::post('reference/food-items/{food_item_id}/allergens', [FoodAllergenController::class, 'store'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::patch('reference/food-items/{food_item_id}/allergens/{food_allergen_id}', [FoodAllergenController::class, 'update'])
    ->middleware("role:{$foodItemWriteRoles}");
Route::delete('reference/food-items/{food_item_id}/allergens/{food_allergen_id}', [FoodAllergenController::class, 'destroy'])
    ->middleware("role:{$foodItemWriteRoles}");

$nutrientReadRoles = implode(',', config('roles.nutrients.read'));
$nutrientWriteRoles = implode(',', config('roles.nutrients.write'));

Route::get('reference/nutrients/lookups', [NutrientController::class, 'lookups'])
    ->middleware("role:{$nutrientReadRoles}");
Route::get('reference/nutrients', [NutrientController::class, 'index'])
    ->middleware("role:{$nutrientReadRoles}");
Route::get('reference/nutrients/{nutrient_id}', [NutrientController::class, 'show'])
    ->middleware("role:{$nutrientReadRoles}");
Route::post('reference/nutrients', [NutrientController::class, 'store'])
    ->middleware("role:{$nutrientWriteRoles}");
Route::patch('reference/nutrients/{nutrient_id}', [NutrientController::class, 'update'])
    ->middleware("role:{$nutrientWriteRoles}");

$allergenReadRoles = implode(',', config('roles.allergens.read'));
$allergenWriteRoles = implode(',', config('roles.allergens.write'));

Route::get('reference/allergens', [AllergenController::class, 'index'])
    ->middleware("role:{$allergenReadRoles}");
Route::get('reference/allergens/{allergen_id}', [AllergenController::class, 'show'])
    ->middleware("role:{$allergenReadRoles}");
Route::post('reference/allergens', [AllergenController::class, 'store'])
    ->middleware("role:{$allergenWriteRoles}");
Route::patch('reference/allergens/{allergen_id}', [AllergenController::class, 'update'])
    ->middleware("role:{$allergenWriteRoles}");
