<?php

namespace App\Http\Requests\Production;

use Illuminate\Foundation\Http\FormRequest;

class CompleteProductionJobRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'actual_quantity' => ['required', 'decimal:0,3', 'min:0'],
            'actual_net_weight_g' => ['required', 'decimal:0,3', 'min:0'],
            'wastage_weight_g' => ['required', 'decimal:0,3', 'min:0'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:2000'],
        ];
    }
}
