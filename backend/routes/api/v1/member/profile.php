<?php

use App\Http\Controllers\Api\NutritionProfileController;
use Illuminate\Support\Facades\Route;

Route::get('member/profile/nutrition', [NutritionProfileController::class, 'show']);
Route::put('member/profile/nutrition', [NutritionProfileController::class, 'upsert']);
