<?php

use App\Http\Controllers\Api\AuditEventController;
use Illuminate\Support\Facades\Route;

$auditReadRoles = implode(',', config('roles.audit.read'));

Route::get('audit/events', [AuditEventController::class, 'index'])
    ->middleware("role:{$auditReadRoles}");
Route::get('audit/events/export', [AuditEventController::class, 'export'])
    ->middleware("role:{$auditReadRoles}");
Route::get('audit/events/{audit_event_id}', [AuditEventController::class, 'show'])
    ->middleware("role:{$auditReadRoles}");
