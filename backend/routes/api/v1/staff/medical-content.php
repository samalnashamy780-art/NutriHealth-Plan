<?php

use App\Http\Controllers\Api\DiseaseStageController;
use App\Http\Controllers\Api\HealthConditionController;
use App\Http\Controllers\Api\HealthIndicatorController;
use Illuminate\Support\Facades\Route;

$indicatorReadRoles = implode(',', config('roles.health_indicators.read'));
$indicatorWriteRoles = implode(',', config('roles.health_indicators.write'));

Route::get('medical/health-indicators', [HealthIndicatorController::class, 'index'])
    ->middleware("role:{$indicatorReadRoles}");
Route::get('medical/health-indicators/{health_indicator_id}', [HealthIndicatorController::class, 'show'])
    ->middleware("role:{$indicatorReadRoles}");
Route::post('medical/health-indicators', [HealthIndicatorController::class, 'store'])
    ->middleware("role:{$indicatorWriteRoles}");
Route::patch('medical/health-indicators/{health_indicator_id}', [HealthIndicatorController::class, 'update'])
    ->middleware("role:{$indicatorWriteRoles}");

$conditionReadRoles = implode(',', config('roles.health_conditions.read'));
$conditionWriteRoles = implode(',', config('roles.health_conditions.write'));

Route::get('medical/health-conditions', [HealthConditionController::class, 'index'])
    ->middleware("role:{$conditionReadRoles}");
Route::get('medical/health-conditions/{health_condition_id}', [HealthConditionController::class, 'show'])
    ->middleware("role:{$conditionReadRoles}");
Route::post('medical/health-conditions', [HealthConditionController::class, 'store'])
    ->middleware("role:{$conditionWriteRoles}");
Route::patch('medical/health-conditions/{health_condition_id}', [HealthConditionController::class, 'update'])
    ->middleware("role:{$conditionWriteRoles}");

$stageReadRoles = implode(',', config('roles.disease_stages.read'));
$stageWriteRoles = implode(',', config('roles.disease_stages.write'));

Route::get('medical/disease-stages', [DiseaseStageController::class, 'index'])
    ->middleware("role:{$stageReadRoles}");
Route::get('medical/disease-stages/{disease_stage_id}', [DiseaseStageController::class, 'show'])
    ->middleware("role:{$stageReadRoles}");
Route::post('medical/disease-stages', [DiseaseStageController::class, 'store'])
    ->middleware("role:{$stageWriteRoles}");
Route::patch('medical/disease-stages/{disease_stage_id}', [DiseaseStageController::class, 'update'])
    ->middleware("role:{$stageWriteRoles}");
