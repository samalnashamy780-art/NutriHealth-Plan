<?php

use App\Http\Controllers\Api\RecipeController;
use Illuminate\Support\Facades\Route;

$recipeReadRoles = implode(',', config('roles.recipes.read'));
$recipeWriteRoles = implode(',', config('roles.recipes.write'));

Route::get('recipes', [RecipeController::class, 'index'])
    ->middleware("role:{$recipeReadRoles}");
Route::get('recipes/{recipe_id}', [RecipeController::class, 'show'])
    ->middleware("role:{$recipeReadRoles}");
Route::post('recipes', [RecipeController::class, 'store'])
    ->middleware("role:{$recipeWriteRoles}");
Route::patch('recipes/{recipe_id}', [RecipeController::class, 'update'])
    ->middleware("role:{$recipeWriteRoles}");
