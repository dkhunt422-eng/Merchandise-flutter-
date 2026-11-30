<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Workforce\EmployeeRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use Illuminate\Http\Request;

class EmployeeController extends Controller
{
    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'employment_status' => ['sometimes', 'string', 'in:active,inactive,on_leave,terminated'],
            'department' => ['sometimes', 'string', 'max:100'],
            'sort_by' => ['sometimes', 'string', 'in:name,employee_code,date_of_joining,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return EmployeeResource::collection(
            Employee::query()
                ->search($filters['q'] ?? null)
                ->when(isset($filters['employment_status']), fn ($query) => $query->where('employment_status', $filters['employment_status']))
                ->when(isset($filters['department']), fn ($query) => $query->where('department', $filters['department']))
                ->orderBy($filters['sort_by'] ?? 'name', $filters['sort_order'] ?? 'asc')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function store(EmployeeRequest $request)
    {
        $attributes = $request->validated();
        $this->authorizeSalaryChange($request, $attributes);
        $employee = Employee::query()->create($attributes);

        return (new EmployeeResource($employee))->response()->setStatusCode(201);
    }

    public function show(Employee $employee): EmployeeResource
    {
        return new EmployeeResource($employee);
    }

    public function update(EmployeeRequest $request, Employee $employee): EmployeeResource
    {
        $attributes = $request->validated();
        $this->authorizeSalaryChange($request, $attributes);
        $employee->update($attributes);

        return new EmployeeResource($employee->refresh());
    }

    public function destroy(Employee $employee)
    {
        $employee->delete();

        return response()->json(['data' => ['message' => 'Employee archived.']]);
    }

    private function authorizeSalaryChange(EmployeeRequest $request, array $attributes): void
    {
        $salaryFields = ['salary_amount', 'salary_frequency'];
        $changesSalary = array_intersect($salaryFields, array_keys($attributes)) !== [];

        if ($changesSalary
            && ! $request->user()->hasPermissionTo('employees.salary.manage')) {
            abort(403, 'You do not have permission to manage salary information.');
        }
    }
}
