<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Workforce\AttendanceRequest;
use App\Http\Resources\AttendanceResource;
use App\Models\AttendanceRecord;
use Illuminate\Support\Facades\DB;
use Illuminate\Http\Request;

class AttendanceController extends Controller
{
    public function index(Request $request)
    {
        $filters = $request->validate([
            'date' => ['sometimes', 'date'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'employee_id' => ['sometimes', 'integer', 'exists:employees,id'],
            'status' => ['sometimes', 'string', 'in:present,late,absent,half_day,leave'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return AttendanceResource::collection(
            AttendanceRecord::query()
                ->with('employee:id,employee_code,name')
                ->when(isset($filters['date']), fn ($query) => $query->whereDate('attendance_date', $filters['date']))
                ->when(isset($filters['from']), fn ($query) => $query->whereDate('attendance_date', '>=', $filters['from']))
                ->when(isset($filters['to']), fn ($query) => $query->whereDate('attendance_date', '<=', $filters['to']))
                ->when(isset($filters['employee_id']), fn ($query) => $query->where('employee_id', $filters['employee_id']))
                ->when(isset($filters['status']), fn ($query) => $query->where('status', $filters['status']))
                ->orderByDesc('attendance_date')
                ->orderBy('employee_id')
                ->paginate($filters['per_page'] ?? 50)
                ->withQueryString(),
        );
    }

    public function store(AttendanceRequest $request): AttendanceResource
    {
        $attributes = $request->validated();
        $employeeId = (int) $attributes['employee_id'];
        $date = $attributes['attendance_date'];
        $now = now();

        DB::table('attendance_records')->upsert(
            [[
                'employee_id' => $employeeId,
                'attendance_date' => $date,
                'status' => $attributes['status'],
                'check_in_at' => $attributes['check_in_at'] ?? null,
                'check_out_at' => $attributes['check_out_at'] ?? null,
                'notes' => $attributes['notes'] ?? null,
                'marked_by' => $request->user()->getKey(),
                'created_at' => $now,
                'updated_at' => $now,
            ]],
            ['employee_id', 'attendance_date'],
            ['status', 'check_in_at', 'check_out_at', 'notes', 'marked_by', 'updated_at'],
        );

        $attendance = AttendanceRecord::query()
            ->where('employee_id', $employeeId)
            ->whereDate('attendance_date', $date)
            ->firstOrFail()
            ->load('employee:id,employee_code,name');

        return new AttendanceResource($attendance);
    }
}
