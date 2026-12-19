<?php

use App\Http\Controllers\Api\DishController;
use App\Http\Controllers\Api\FoodGroupController;
use App\Http\Controllers\Api\MeasurementUnitController;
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
