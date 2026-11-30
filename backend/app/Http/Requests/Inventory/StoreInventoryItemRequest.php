<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreInventoryItemRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->canManageRates()
            || ! $this->hasAny(['purchase_rate', 'sale_rate', 'making_charge', 'wastage_percent']);
    }

    public function rules(): array
    {
        return [
            'category_id' => ['nullable', 'integer', 'exists:inventory_categories,id'],
            'sku' => ['required', 'string', 'max:80', Rule::unique('inventory_items', 'sku')],
            'name' => ['required', 'string', 'max:180'],
            'material_type' => ['nullable', 'string', 'max:80'],
            'purity_percent' => ['nullable', 'numeric', 'decimal:0,3', 'between:0,100'],
            'unit' => ['required', 'string', 'max:30'],
            'gross_weight_g' => ['nullable', 'numeric', 'decimal:0,3', 'min:0'],
            'net_weight_g' => ['nullable', 'numeric', 'decimal:0,3', 'min:0', 'lte:gross_weight_g'],
            'reorder_level' => ['sometimes', 'numeric', 'decimal:0,3', 'min:0'],
            'purchase_rate' => ['nullable', 'numeric', 'decimal:0,2', 'min:0'],
            'sale_rate' => ['nullable', 'numeric', 'decimal:0,2', 'min:0'],
            'making_charge' => ['sometimes', 'numeric', 'decimal:0,2', 'min:0'],
            'wastage_percent' => ['sometimes', 'numeric', 'decimal:0,3', 'between:0,100'],
            'notes' => ['nullable', 'string', 'max:5000'],
            'opening_quantity' => ['sometimes', 'numeric', 'decimal:0,3', 'min:0'],
            'opening_net_weight_g' => ['sometimes', 'numeric', 'decimal:0,3', 'min:0'],
        ];
    }

    private function canManageRates(): bool
    {
        return $this->user()?->hasPermissionTo('inventory.rates.manage') ?? false;
    }
}
