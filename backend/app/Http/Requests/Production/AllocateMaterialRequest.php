<?php

namespace App\Http\Requests\Production;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class AllocateMaterialRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'inventory_item_id' => ['required', 'integer', Rule::exists('inventory_items', 'id')->whereNull('deleted_at')],
            'quantity' => ['required', 'decimal:0,3', 'min:0'],
            'net_weight_g' => ['required', 'decimal:0,3', 'min:0'],
            'notes' => ['required', 'string', 'min:3', 'max:1000'],
        ];
    }
}
