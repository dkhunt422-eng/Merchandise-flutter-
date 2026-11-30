<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RequirePermission
{
    public function handle(Request $request, Closure $next, string ...$permissions): Response
    {
        $user = $request->user();

        $allowed = $user !== null && collect($permissions)
            ->contains(fn (string $permission): bool => $user->hasPermissionTo($permission));

        if (! $allowed) {
            return response()->json(['message' => 'You are not allowed to perform this action.'], 403);
        }

        return $next($request);
    }
}
