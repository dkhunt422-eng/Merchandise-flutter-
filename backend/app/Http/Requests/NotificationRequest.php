<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class NotificationRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'user_id' => ['required', 'integer', 'exists:users,id'],
            'title' => ['required', 'string', 'max:180'],
            'message' => ['required', 'string', 'max:4000'],
            'type' => ['sometimes', 'string', Rule::in(['info', 'success', 'warning', 'error', 'leave', 'inventory', 'production', 'finance'])],
            'action_url' => ['sometimes', 'nullable', 'string', 'max:255'],
        ];
    }
}
