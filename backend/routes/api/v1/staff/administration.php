<?php

use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\LibraryExportController;
use Illuminate\Support\Facades\Route;

$dashboardReadRoles = implode(',', config('roles.dashboard.read'));

Route::get('administration/dashboard', [DashboardController::class, 'show'])
    ->middleware("role:{$dashboardReadRoles}");
Route::get('administration/library-export', [LibraryExportController::class, 'export'])
    ->middleware("role:{$dashboardReadRoles}");
