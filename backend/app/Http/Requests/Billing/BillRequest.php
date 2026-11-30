<?php

namespace App\Http\Requests\Billing;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use App\Http\Requests\Concerns\ValidatesGrossNetWeights;

class BillRequest extends FormRequest
{
    use ValidatesGrossNetWeights;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $bill = $this->route('bill');
        $billId = is_object($bill) && method_exists($bill, 'getKey') ? $bill->getKey() : $bill;

        return [
            'bill_number' => [
                'required', 'string', 'max:80',
                Rule::unique('sales_bills', 'bill_number')->ignore($billId),
            ],
            'customer_id' => ['required', 'integer', 'exists:customers,id'],
            'billed_at' => ['required', 'date'],
            'due_date' => ['sometimes', 'nullable', 'date', 'after_or_equal:billed_at'],
            'discount_amount' => ['sometimes', 'decimal:0,2', 'min:0'],
            'tax_percent' => ['sometimes', 'decimal:0,3', 'min:0', 'max:100'],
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
