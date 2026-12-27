<?php

use App\Http\Controllers\Api\DataReleaseBatchImportController;
use App\Http\Controllers\Api\DataReleaseCompareController;
use App\Http\Controllers\Api\DataReleaseController;
use App\Http\Controllers\Api\DataReleaseGovernanceController;
use App\Http\Controllers\Api\DataSourceController;
use Illuminate\Support\Facades\Route;

$dataReleaseReadRoles = implode(',', config('roles.data_releases.read'));
$dataReleaseWriteRoles = implode(',', config('roles.data_releases.write'));

Route::get('governance/data-releases', [DataReleaseController::class, 'index'])
    ->middleware("role:{$dataReleaseReadRoles}");
Route::get('governance/data-releases/compare', [DataReleaseCompareController::class, 'compare'])
    ->middleware("role:{$dataReleaseReadRoles}");
Route::get('governance/data-releases/{data_release_id}', [DataReleaseController::class, 'show'])
    ->middleware("role:{$dataReleaseReadRoles}");
Route::post('governance/data-releases', [DataReleaseController::class, 'store'])
    ->middleware("role:{$dataReleaseWriteRoles}");
Route::patch('governance/data-releases/{data_release_id}', [DataReleaseController::class, 'update'])
    ->middleware("role:{$dataReleaseWriteRoles}");

$dataReleaseSubmitRoles = implode(',', config('roles.data_releases.submit'));
$dataReleaseReviewRoles = implode(',', config('roles.data_releases.review'));
$dataReleasePublishRoles = implode(',', config('roles.data_releases.publish'));
$dataReleaseArchiveRoles = implode(',', config('roles.data_releases.archive'));

Route::post('governance/data-releases/{data_release_id}/import', [DataReleaseBatchImportController::class, 'import'])
    ->middleware("role:{$dataReleaseWriteRoles}");
Route::post('governance/data-releases/{data_release_id}/submit', [DataReleaseGovernanceController::class, 'submit'])
    ->middleware("role:{$dataReleaseSubmitRoles}");
Route::get('governance/data-releases/{data_release_id}/validation', [DataReleaseGovernanceController::class, 'validation'])
    ->middleware("role:{$dataReleaseReadRoles}");
Route::post('governance/data-releases/{data_release_id}/review', [DataReleaseGovernanceController::class, 'review'])
    ->middleware("role:{$dataReleaseReviewRoles}");
Route::post('governance/data-releases/{data_release_id}/return-to-draft', [DataReleaseGovernanceController::class, 'returnToDraft'])
    ->middleware("role:{$dataReleaseSubmitRoles}");
Route::post('governance/data-releases/{data_release_id}/publish', [DataReleaseGovernanceController::class, 'publish'])
    ->middleware("role:{$dataReleasePublishRoles}");
Route::post('governance/data-releases/{data_release_id}/archive', [DataReleaseGovernanceController::class, 'archive'])
    ->middleware("role:{$dataReleaseArchiveRoles}");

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
