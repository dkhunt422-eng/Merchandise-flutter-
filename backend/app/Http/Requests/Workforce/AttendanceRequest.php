<?php

namespace App\Http\Requests\Workforce;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class AttendanceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'employee_id' => ['required', 'integer', Rule::exists('employees', 'id')->whereNull('deleted_at')],
            'attendance_date' => ['required', 'date'],
            'status' => ['required', 'string', Rule::in(['present', 'late', 'absent', 'half_day', 'leave'])],
            'check_in_at' => ['sometimes', 'nullable', 'date_format:H:i'],
            'check_out_at' => ['sometimes', 'nullable', 'date_format:H:i', 'after:check_in_at'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:2000'],
        ];
    }
}
