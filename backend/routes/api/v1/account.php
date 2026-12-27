<?php

use App\Http\Controllers\Api\AuthController;
use Illuminate\Support\Facades\Route;

Route::get('auth/account', [AuthController::class, 'account']);
Route::post('auth/logout', [AuthController::class, 'logout']);
Route::post('auth/password', [AuthController::class, 'changePassword']);
