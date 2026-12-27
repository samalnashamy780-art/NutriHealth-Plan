<?php
use App\Http\Controllers\Api\CriteriaTestBenchController;
use App\Http\Controllers\Api\IndicatorCriterionController;
use App\Http\Controllers\Api\NutrientCriterionController;
use Illuminate\Support\Facades\Route;

$readRoles = implode(',', config('roles.criteria.read'));
$writeRoles = implode(',', config('roles.criteria.write'));

Route::post('criteria/evaluate-profile', [CriteriaTestBenchController::class, 'evaluate'])
    ->middleware("role:{$readRoles}");

Route::get('criteria/nutrient', [NutrientCriterionController::class, 'index'])
    ->middleware("role:{$readRoles}");
Route::get('criteria/nutrient/{nutrient_criterion_id}', [NutrientCriterionController::class, 'show'])
    ->middleware("role:{$readRoles}");
Route::post('criteria/nutrient', [NutrientCriterionController::class, 'store'])
    ->middleware("role:{$writeRoles}");
Route::patch('criteria/nutrient/{nutrient_criterion_id}', [NutrientCriterionController::class, 'update'])
    ->middleware("role:{$writeRoles}");

Route::get('criteria/indicator', [IndicatorCriterionController::class, 'index'])
    ->middleware("role:{$readRoles}");
Route::get('criteria/indicator/{indicator_criterion_id}', [IndicatorCriterionController::class, 'show'])
    ->middleware("role:{$readRoles}");
Route::post('criteria/indicator', [IndicatorCriterionController::class, 'store'])
    ->middleware("role:{$writeRoles}");
Route::patch('criteria/indicator/{indicator_criterion_id}', [IndicatorCriterionController::class, 'update'])
    ->middleware("role:{$writeRoles}");
