<?php

use App\Http\Controllers\Api\DataReleaseController;
use App\Http\Controllers\Api\DataSourceController;
use Illuminate\Support\Facades\Route;

$dataReleaseReadRoles = implode(',', config('roles.data_releases.read'));
$dataReleaseWriteRoles = implode(',', config('roles.data_releases.write'));

Route::get('governance/data-releases', [DataReleaseController::class, 'index'])
    ->middleware("role:{$dataReleaseReadRoles}");
Route::get('governance/data-releases/{data_release_id}', [DataReleaseController::class, 'show'])
    ->middleware("role:{$dataReleaseReadRoles}");
Route::post('governance/data-releases', [DataReleaseController::class, 'store'])
    ->middleware("role:{$dataReleaseWriteRoles}");
Route::patch('governance/data-releases/{data_release_id}', [DataReleaseController::class, 'update'])
    ->middleware("role:{$dataReleaseWriteRoles}");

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
