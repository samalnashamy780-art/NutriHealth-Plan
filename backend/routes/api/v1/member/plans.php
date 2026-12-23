<?php

use App\Http\Controllers\Api\NutritionPlanController;
use Illuminate\Support\Facades\Route;

Route::middleware('role:member')->group(function (): void {
    Route::get('member/plans', [NutritionPlanController::class, 'index'])->name('plans.index');
    Route::post('member/plans', [NutritionPlanController::class, 'store'])->name('plans.store');
    Route::get('member/plans/{nutrition_plan_id}', [NutritionPlanController::class, 'show'])
        ->whereNumber('nutrition_plan_id')
        ->name('plans.show');
});
