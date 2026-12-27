<?php

use App\Http\Controllers\Api\TeamAccountController;
use Illuminate\Support\Facades\Route;

$teamManageRoles = implode(',', config('roles.team.manage'));

Route::get('team/accounts', [TeamAccountController::class, 'index'])
    ->middleware("role:{$teamManageRoles}");
Route::post('team/accounts', [TeamAccountController::class, 'store'])
    ->middleware("role:{$teamManageRoles}");
Route::patch('team/accounts/{user_id}/status', [TeamAccountController::class, 'updateStatus'])
    ->middleware("role:{$teamManageRoles}");
