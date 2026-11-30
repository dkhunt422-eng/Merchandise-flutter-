<?php

namespace App\Http\Requests\Access;

use App\Models\Role;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class RoleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $role = $this->route('role');
        $creating = ! ($role instanceof Role);

        return [
            'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:80', Rule::unique('roles', 'name')->ignore($role?->id)],
            'slug' => [$creating ? 'required' : 'prohibited', 'string', 'max:100', 'alpha_dash', Rule::unique('roles', 'slug')->ignore($role?->id)],
            'description' => ['sometimes', 'nullable', 'string', 'max:1000'],
            'permission_ids' => [$creating ? 'required' : 'sometimes', 'array', 'max:200'],
            'permission_ids.*' => ['required', 'integer', 'distinct', 'exists:permissions,id'],
        ];
    }
}
