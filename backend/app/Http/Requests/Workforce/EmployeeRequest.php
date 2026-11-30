<?php

namespace App\Http\Requests\Workforce;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class EmployeeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $employee = $this->route('employee');

        return [
            'user_id' => ['sometimes', 'nullable', 'integer', 'exists:users,id', Rule::unique('employees', 'user_id')->ignore($employee?->id)],
            'employee_code' => ['required', 'string', 'max:60', Rule::unique('employees', 'employee_code')->ignore($employee?->id)],
            'name' => ['required', 'string', 'max:180'],
            'email' => ['sometimes', 'nullable', 'email', 'max:190'],
            'phone' => ['sometimes', 'nullable', 'string', 'max:32'],
            'job_title' => ['sometimes', 'nullable', 'string', 'max:120'],
            'department' => ['sometimes', 'nullable', 'string', 'max:100'],
            'employment_status' => ['sometimes', 'string', Rule::in(['active', 'inactive', 'on_leave', 'terminated'])],
            'date_of_joining' => ['sometimes', 'nullable', 'date'],
            'salary_amount' => ['sometimes', 'nullable', 'decimal:0,2', 'min:0'],
            'salary_frequency' => ['sometimes', 'string', Rule::in(['weekly', 'biweekly', 'monthly', 'annual'])],
            'address' => ['sometimes', 'nullable', 'string', 'max:4000'],
            'emergency_contact_name' => ['sometimes', 'nullable', 'string', 'max:180'],
            'emergency_contact_phone' => ['sometimes', 'nullable', 'string', 'max:32'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:4000'],
        ];
    }
}
