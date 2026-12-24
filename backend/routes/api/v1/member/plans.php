<?php

use App\Http\Controllers\Api\NutritionPlanController;
use App\Http\Controllers\Api\PlanMealController;
use App\Http\Controllers\Api\PlanMealItemController;
use Illuminate\Support\Facades\Route;

Route::middleware('role:member')->group(function (): void {
    Route::get('member/plans', [NutritionPlanController::class, 'index'])->name('plans.index');
    Route::post('member/plans', [NutritionPlanController::class, 'store'])->name('plans.store');
    Route::get('member/plans/{nutrition_plan_id}', [NutritionPlanController::class, 'show'])
        ->whereNumber('nutrition_plan_id')
        ->name('plans.show');
    Route::get('member/plans/{nutrition_plan_id}/meals', [PlanMealController::class, 'index'])
        ->whereNumber('nutrition_plan_id')->name('plans.meals.index');
    Route::post('member/plans/{nutrition_plan_id}/meals', [PlanMealController::class, 'store'])
        ->whereNumber('nutrition_plan_id')->name('plans.meals.store');
    Route::patch('member/plans/{nutrition_plan_id}/meals/{plan_meal_id}', [PlanMealController::class, 'update'])
        ->whereNumber(['nutrition_plan_id', 'plan_meal_id'])->name('plans.meals.update');
    Route::delete('member/plans/{nutrition_plan_id}/meals/{plan_meal_id}', [PlanMealController::class, 'destroy'])
        ->whereNumber(['nutrition_plan_id', 'plan_meal_id'])->name('plans.meals.destroy');
    Route::get('member/plans/{nutrition_plan_id}/meals/{plan_meal_id}/items', [PlanMealItemController::class, 'index'])
        ->whereNumber(['nutrition_plan_id', 'plan_meal_id'])->name('plans.meals.items.index');
    Route::post('member/plans/{nutrition_plan_id}/meals/{plan_meal_id}/items', [PlanMealItemController::class, 'store'])
        ->whereNumber(['nutrition_plan_id', 'plan_meal_id'])->name('plans.meals.items.store');
    Route::patch('member/plans/{nutrition_plan_id}/meals/{plan_meal_id}/items/{plan_meal_item_id}', [PlanMealItemController::class, 'update'])
        ->whereNumber(['nutrition_plan_id', 'plan_meal_id', 'plan_meal_item_id'])->name('plans.meals.items.update');
    Route::delete('member/plans/{nutrition_plan_id}/meals/{plan_meal_id}/items/{plan_meal_item_id}', [PlanMealItemController::class, 'destroy'])
        ->whereNumber(['nutrition_plan_id', 'plan_meal_id', 'plan_meal_item_id'])->name('plans.meals.items.destroy');
});
