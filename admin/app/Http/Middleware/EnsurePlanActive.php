<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Symfony\Component\HttpFoundation\Response;

class EnsurePlanActive
{
    private const MESSAGE = 'Site is under maintenance. Please renew your plan.';

    public function handle(Request $request, Closure $next): Response
    {
        $validUntil = config('app.plan_valid_until');

        if (! $validUntil || now()->lte(Carbon::parse($validUntil)->endOfDay()) || $request->is('up', 'terms', 'privacy')) {
            return $next($request);
        }

        // Runs before any session or database work.
        return $request->is('api/*') || $request->expectsJson()
            ? response()->json(['success' => false, 'message' => self::MESSAGE], 503)
            : response()->view('plan-expired', ['message' => self::MESSAGE], 503);
    }
}
