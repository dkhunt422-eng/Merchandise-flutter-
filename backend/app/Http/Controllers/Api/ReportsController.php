<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Reports\ReportQueryRequest;
use App\Services\ReportsService;

class ReportsController extends Controller
{
    public function __construct(private readonly ReportsService $reports)
    {
    }

    public function show(ReportQueryRequest $request, string $report): array
    {
        return ['data' => $this->reports->run(
            $request->user(),
            $report,
            $request->validated(),
        )];
    }
}
