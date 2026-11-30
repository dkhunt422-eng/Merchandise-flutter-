<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Throwable;

class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        try {
            DB::select('SELECT 1');
        } catch (Throwable) {
            return response()->json([
                'data' => [
                    'status' => 'degraded',
                    'database' => 'unavailable',
                ],
            ], 503);
        }

        return response()->json([
            'data' => [
                'status' => 'ok',
                'database' => 'ok',
            ],
        ]);
    }
}
