<?php

namespace App\Http\Requests\Production;

use Illuminate\Foundation\Http\FormRequest;

class RecordMaterialUseRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'consumed_quantity' => ['required', 'decimal:0,3', 'min:0'],
            'consumed_net_weight_g' => ['required', 'decimal:0,3', 'min:0'],
            'notes' => ['sometimes', 'nullable', 'string', 'max:1000'],
        ];
    }
}
