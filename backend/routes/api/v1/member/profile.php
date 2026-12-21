<?php

use App\Http\Controllers\Api\HealthObservationController;
use App\Http\Controllers\Api\NutritionProfileController;
use Illuminate\Support\Facades\Route;

Route::get('member/profile/nutrition', [NutritionProfileController::class, 'show']);
Route::put('member/profile/nutrition', [NutritionProfileController::class, 'upsert']);
Route::get('member/profile/health-observations', [HealthObservationController::class, 'index']);
Route::get('member/profile/health-observations/{observation_id}', [HealthObservationController::class, 'show']);
Route::post('member/profile/health-observations', [HealthObservationController::class, 'store']);
Route::delete('member/profile/health-observations/{observation_id}', [HealthObservationController::class, 'destroy']);
