<?php

namespace App\Http\Requests\Production;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateProductionJobRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $job = $this->route('job');

        return [
            'job_number' => ['required', 'string', 'max:80', Rule::unique('production_jobs', 'job_number')->whereNull('deleted_at')->ignore($job?->id)],
            'product_name' => ['required', 'string', 'max:180'],
            'finished_item_id' => ['required', 'integer', Rule::exists('inventory_items', 'id')->whereNull('deleted_at')],
            'target_quantity' => ['sometimes', 'decimal:0,3', 'min:0'],
            'target_net_weight_g' => ['sometimes', 'decimal:0,3', 'min:0'],
            'priority' => ['sometimes', 'string', Rule::in(['low', 'normal', 'high', 'urgent'])],
            'due_date' => ['sometimes', 'nullable', 'date'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:4000'],
            'employee_ids' => ['sometimes', 'array', 'max:50'],
            'employee_ids.*' => ['integer', 'distinct', 'exists:employees,id'],
            'stages' => ['sometimes', 'array', 'max:30'],
            'stages.*' => ['required', 'string', 'max:100', 'distinct'],
        ];
    }
}
