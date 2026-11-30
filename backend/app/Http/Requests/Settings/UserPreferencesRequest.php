<?php

namespace App\Http\Requests\Settings;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class UserPreferencesRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'theme_mode' => ['required', 'string', Rule::in(['system', 'light', 'dark'])],
            'compact_mode' => ['required', 'boolean'],
        ];
    }
}
