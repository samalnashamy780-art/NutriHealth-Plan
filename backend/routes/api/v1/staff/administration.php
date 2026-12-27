<?php

use App\Http\Controllers\Api\DashboardController;
use Illuminate\Support\Facades\Route;

$dashboardReadRoles = implode(',', config('roles.dashboard.read'));

Route::get('administration/dashboard', [DashboardController::class, 'show'])
    ->middleware("role:{$dashboardReadRoles}");
