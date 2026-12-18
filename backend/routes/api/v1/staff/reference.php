<?php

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
