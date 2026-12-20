<?php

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
