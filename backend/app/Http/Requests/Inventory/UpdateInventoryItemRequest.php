<?php

namespace App\Http\Requests\Inventory;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UpdateInventoryItemRequest extends FormRequest
{
    public function authorize(): bool
    {
        return ($this->user()?->hasPermissionTo('inventory.rates.manage') ?? false)
            || ! $this->hasAny(['purchase_rate', 'sale_rate', 'making_charge', 'wastage_percent']);
    }

    public function rules(): array
    {
        $item = $this->route('inventoryItem');

        return [
            'category_id' => ['nullable', 'integer', 'exists:inventory_categories,id'],
            'sku' => ['required', 'string', 'max:80', Rule::unique('inventory_items', 'sku')->ignore($item?->getKey())],
            'name' => ['required', 'string', 'max:180'],
            'material_type' => ['nullable', 'string', 'max:80'],
            'purity_percent' => ['nullable', 'numeric', 'decimal:0,3', 'between:0,100'],
            'unit' => ['required', 'string', 'max:30'],
            'gross_weight_g' => ['nullable', 'numeric', 'decimal:0,3', 'min:0'],
            'net_weight_g' => ['nullable', 'numeric', 'decimal:0,3', 'min:0', 'lte:gross_weight_g'],
            'reorder_level' => ['required', 'numeric', 'decimal:0,3', 'min:0'],
            'purchase_rate' => ['nullable', 'numeric', 'decimal:0,2', 'min:0'],
            'sale_rate' => ['nullable', 'numeric', 'decimal:0,2', 'min:0'],
            'making_charge' => ['required', 'numeric', 'decimal:0,2', 'min:0'],
            'wastage_percent' => ['required', 'numeric', 'decimal:0,3', 'between:0,100'],
            'notes' => ['nullable', 'string', 'max:5000'],
        ];
    }
}
