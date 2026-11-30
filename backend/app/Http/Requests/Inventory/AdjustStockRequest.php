<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;

class AdjustStockRequest extends FormRequest
{
    public function authorize(): bool
    {
        return ! $this->exists('unit_rate')
            || ($this->user()?->hasPermissionTo('inventory.rates.manage') ?? false);
    }

    public function rules(): array
    {
        return [
            'quantity_delta' => ['required', 'numeric', 'decimal:0,3'],
            'net_weight_delta_g' => ['required', 'numeric', 'decimal:0,3'],
            'unit_rate' => ['nullable', 'numeric', 'decimal:0,2', 'min:0'],
            'reference_code' => ['nullable', 'string', 'max:100'],
            'notes' => ['required', 'string', 'max:2000'],
        ];
    }
}
