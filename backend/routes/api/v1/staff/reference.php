<?php

use App\Http\Controllers\Api\MeasurementUnitController;
use Illuminate\Support\Facades\Route;

Route::get('reference/measurement-units', [MeasurementUnitController::class, 'index']);
Route::post('reference/measurement-units', [MeasurementUnitController::class, 'store']);
Route::post('reference/measurement-units/import', [MeasurementUnitController::class, 'import']);
Route::patch('reference/measurement-units/{unit_id}', [MeasurementUnitController::class, 'update']);
