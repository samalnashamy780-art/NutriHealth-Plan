<?php

use App\Http\Controllers\Api\DataSourceController;
use Illuminate\Support\Facades\Route;

$dataSourceReadRoles = implode(',', config('roles.data_sources.read'));
$dataSourceWriteRoles = implode(',', config('roles.data_sources.write'));

Route::get('governance/data-sources', [DataSourceController::class, 'index'])
    ->middleware("role:{$dataSourceReadRoles}");
Route::get('governance/data-sources/{data_source_id}', [DataSourceController::class, 'show'])
    ->middleware("role:{$dataSourceReadRoles}");
Route::post('governance/data-sources', [DataSourceController::class, 'store'])
    ->middleware("role:{$dataSourceWriteRoles}");
Route::patch('governance/data-sources/{data_source_id}', [DataSourceController::class, 'update'])
    ->middleware("role:{$dataSourceWriteRoles}");
