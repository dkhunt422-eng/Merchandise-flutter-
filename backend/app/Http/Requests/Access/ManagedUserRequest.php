<?php

namespace App\Http\Requests\Access;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ManagedUserRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $user = $this->route('user');
        $creating = ! ($user instanceof User);

        return [
            'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:255'],
            'email' => [
                $creating ? 'required' : 'sometimes',
                'email:rfc',
                'max:254',
                Rule::unique('users', 'email')->ignore($user?->id),
            ],
            'phone' => ['sometimes', 'nullable', 'string', 'max:32', Rule::unique('users', 'phone')->ignore($user?->id)],
            'password' => [$creating ? 'required' : 'sometimes', 'nullable', 'string', 'min:12', 'confirmed'],
            'password_confirmation' => ['required_with:password', 'nullable', 'string', 'min:12'],
            'is_active' => ['sometimes', 'boolean'],
            'role_ids' => [$creating ? 'required' : 'sometimes', 'array', 'min:1', 'max:50'],
            'role_ids.*' => ['required', 'integer', 'distinct', 'exists:roles,id'],
            'employee_id' => ['sometimes', 'nullable', 'integer', 'exists:employees,id'],
        ];
    }
}
