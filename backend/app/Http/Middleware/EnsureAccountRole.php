<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureAccountRole
{
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();
        $allowedRoles = [];
        foreach ($roles as $roleGroup) {
            foreach (explode(',', $roleGroup) as $role) {
                $allowedRoles[] = trim($role);
            }
        }

        if (! $user || ! in_array($user->account_role, $allowedRoles, true)) {
            return response()->json([
                'message' => 'Insufficient staff permission.',
                'code' => 'forbidden',
            ], 403);
        }

        return $next($request);
    }
}
