<?php

use Illuminate\Support\Facades\Route;

Route::prefix('v1')->name('api.v1.')->group(function (): void {
    require __DIR__.'/api/v1/public.php';

    Route::middleware('auth:sanctum')->name('auth.')->group(function (): void {
        require __DIR__.'/api/v1/account.php';
    });

    Route::middleware('auth:sanctum')->name('member.')->group(function (): void {
        require __DIR__.'/api/v1/member/adherence.php';
        require __DIR__.'/api/v1/member/guidance.php';
        require __DIR__.'/api/v1/member/library.php';
        require __DIR__.'/api/v1/member/plans.php';
        require __DIR__.'/api/v1/member/profile.php';
        require __DIR__.'/api/v1/member/sync.php';
    });

    Route::prefix('staff')->middleware('auth:sanctum')->name('staff.')->group(function (): void {
        require __DIR__.'/api/v1/staff/administration.php';
        require __DIR__.'/api/v1/staff/audit.php';
        require __DIR__.'/api/v1/staff/criteria.php';
        require __DIR__.'/api/v1/staff/food-catalog.php';
        require __DIR__.'/api/v1/staff/governance.php';
        require __DIR__.'/api/v1/staff/medical-content.php';
        require __DIR__.'/api/v1/staff/recipes.php';
        require __DIR__.'/api/v1/staff/reference.php';
        require __DIR__.'/api/v1/staff/team.php';
    });
});
