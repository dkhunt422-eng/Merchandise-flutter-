<?php

namespace App\Http\Requests\Purchasing;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use App\Http\Requests\Concerns\ValidatesGrossNetWeights;

class PurchaseRequest extends FormRequest
{
    use ValidatesGrossNetWeights;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $purchase = $this->route('purchase');
        $purchaseId = is_object($purchase) && method_exists($purchase, 'getKey')
            ? $purchase->getKey()
            : $purchase;

        return [
            'purchase_number' => [
                'required', 'string', 'max:80',
                Rule::unique('purchase_orders', 'purchase_number')->ignore($purchaseId),
            ],
            'supplier_id' => ['required', 'integer', 'exists:suppliers,id'],
            'purchased_at' => ['required', 'date'],
            'due_date' => ['sometimes', 'nullable', 'date', 'after_or_equal:purchased_at'],
            'discount_amount' => ['sometimes', 'decimal:0,2', 'min:0'],
            'tax_percent' => ['sometimes', 'decimal:0,3', 'min:0', 'max:100'],
            'order_status' => $this->isMethod('POST')
                ? ['sometimes', Rule::in(['draft', 'received'])]
                : ['prohibited'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:4000'],
            'items' => ['required', 'array', 'min:1', 'max:100'],
            'items.*.inventory_item_id' => ['required', 'integer', 'exists:inventory_items,id'],
            'items.*.quantity' => ['required', 'decimal:0,3', 'min:0'],
            'items.*.gross_weight_g' => ['sometimes', 'nullable', 'decimal:0,3', 'min:0'],
            'items.*.net_weight_g' => ['required', 'decimal:0,3', 'min:0'],
            'items.*.unit_rate' => ['required', 'decimal:0,2', 'min:0'],
            'items.*.making_charge' => ['sometimes', 'decimal:0,2', 'min:0'],
        ];
    }
}
