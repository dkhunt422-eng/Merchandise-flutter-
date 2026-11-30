<?php

namespace App\Services;

use App\Models\Employee;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\PersonalAccessToken;

class AccessManagementService
{
    public function createUser(User $actor, array $attributes): User
    {
        return DB::transaction(function () use ($actor, $attributes): User {
            $roleIds = $attributes['role_ids'];
            $this->authorizeRoleAssignment($actor, $roleIds);
            $employeeId = $attributes['employee_id'] ?? null;
            unset($attributes['role_ids'], $attributes['employee_id'], $attributes['password_confirmation']);

            $user = User::query()->create([
                ...$attributes,
                'is_active' => $attributes['is_active'] ?? true,
            ]);
            $user->roles()->sync($roleIds);

            if ($employeeId !== null) {
                $this->assignEmployee($user, $employeeId);
            }

            return $user->load(['roles.permissions', 'employee']);
        });
    }

    public function updateUser(User $actor, User $user, array $attributes): User
    {
        return DB::transaction(function () use ($actor, $user, $attributes): User {
            $user = User::query()->lockForUpdate()->findOrFail($user->getKey());
            $roleIds = $attributes['role_ids'] ?? null;
            if ($roleIds !== null) {
                $this->authorizeRoleAssignment($actor, $roleIds);
            }
            $employeeId = $attributes['employee_id'] ?? null;
            $setsEmployee = array_key_exists('employee_id', $attributes);
            $hasPassword = isset($attributes['password']) && $attributes['password'] !== '';
            $newPassword = $hasPassword ? $attributes['password'] : null;
            unset(
                $attributes['role_ids'],
                $attributes['employee_id'],
                $attributes['password'],
                $attributes['password_confirmation'],
            );

            if ($user->is($actor) && array_key_exists('is_active', $attributes) && ! $attributes['is_active']) {
                throw ValidationException::withMessages(['is_active' => 'You cannot deactivate your own account.']);
            }

            $this->protectLastAccessManager($user, $attributes, $roleIds);

            $user->fill($attributes);
            $user->save();

            if ($roleIds !== null) {
                $user->roles()->sync($roleIds);
                $user->load('roles.permissions');
                if ($user->is($actor) && ! $user->hasPermissionTo('users.manage')) {
                    throw ValidationException::withMessages([
                        'role_ids' => 'You cannot remove your own user-management access.',
                    ]);
                }
            }

            if ($setsEmployee) {
                $this->assignEmployee($user, $employeeId);
            }

            if ($hasPassword) {
                $user->forceFill(['password' => $newPassword]);
                $user->save();
                $this->revokeOtherTokens($user, $actor);
            } elseif (array_key_exists('is_active', $attributes) && ! $attributes['is_active']) {
                $user->tokens()->delete();
            }

            return $user->refresh()->load(['roles.permissions', 'employee']);
        });
    }

    public function archiveUser(User $actor, User $user): void
    {
        DB::transaction(function () use ($actor, $user): void {
            $user = User::query()->lockForUpdate()->findOrFail($user->getKey());
            if ($user->is($actor)) {
                throw ValidationException::withMessages(['user' => 'You cannot archive your own account.']);
            }

            $this->protectLastAccessManager($user, ['is_active' => false], []);
            $user->employee()->update(['user_id' => null]);
            $user->tokens()->delete();
            $user->delete();
        });
    }

    public function saveRole(?Role $role, array $attributes): Role
    {
        return DB::transaction(function () use ($role, $attributes): Role {
            $permissionIds = $attributes['permission_ids'] ?? null;
            unset($attributes['permission_ids']);
            $wasAccessManager = false;

            if ($role !== null) {
                $role = Role::query()->lockForUpdate()->findOrFail($role->getKey());
                $wasAccessManager = $role->permissions()->where('slug', 'roles.manage')->exists();
                unset($attributes['slug']);
            } else {
                $role = new Role();
            }

            $role->fill($attributes);
            $role->save();

            if ($permissionIds !== null) {
                if ($role->slug === 'admin') {
                    $required = Permission::query()
                        ->whereIn('slug', ['users.manage', 'roles.manage'])
                        ->pluck('id')
                        ->all();
                    if (array_diff($required, $permissionIds) !== []) {
                        throw ValidationException::withMessages([
                            'permission_ids' => 'The administrator role must keep user and role management permissions.',
                        ]);
                    }
                }
                $role->permissions()->sync($permissionIds);
                if ($wasAccessManager && ! in_array(
                    Permission::query()->where('slug', 'roles.manage')->value('id'),
                    $permissionIds,
                )) {
                    $anotherManagerExists = User::query()
                        ->where('is_active', true)
                        ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'roles.manage'))
                        ->exists();
                    if (! $anotherManagerExists) {
                        throw ValidationException::withMessages([
                            'permission_ids' => 'At least one active account must keep role-management access.',
                        ]);
                    }
                }
            }

            return $role->refresh()->load('permissions')->loadCount('users');
        });
    }

    public function deleteRole(Role $role): void
    {
        DB::transaction(function () use ($role): void {
            $role = Role::query()->lockForUpdate()->findOrFail($role->getKey());
            if ($role->slug === 'admin') {
                abort(409, 'The administrator role cannot be deleted.');
            }
            if ($role->users()->exists()) {
                abort(409, "Reassign this role's users before deleting the role.");
            }

            $role->delete();
        });
    }

    private function assignEmployee(User $user, ?int $employeeId): void
    {
        $currentEmployee = Employee::query()
            ->where('user_id', $user->getKey())
            ->lockForUpdate()
            ->first();

        if ($employeeId === null) {
            $currentEmployee?->update(['user_id' => null]);

            return;
        }

        $employee = Employee::query()->lockForUpdate()->findOrFail($employeeId);
        if ($employee->user_id !== null && (int) $employee->user_id !== (int) $user->getKey()) {
            throw ValidationException::withMessages([
                'employee_id' => 'This employee is already linked to another account.',
            ]);
        }

        if ($currentEmployee !== null && $currentEmployee->isNot($employee)) {
            $currentEmployee->update(['user_id' => null]);
        }
        $employee->update(['user_id' => $user->getKey()]);
    }

    /** @param array<string, mixed> $attributes @param list<int>|null $roleIds */
    private function protectLastAccessManager(User $user, array $attributes, ?array $roleIds): void
    {
        $isActive = $attributes['is_active'] ?? $user->is_active;
        $hasAccessManagement = $roleIds === null
            ? $user->hasPermissionTo('roles.manage')
            : Role::query()->whereKey($roleIds)
                ->whereHas('permissions', fn ($query) => $query->where('slug', 'roles.manage'))
                ->exists();

        if ($isActive && $hasAccessManagement) {
            return;
        }

        $anotherManagerExists = User::query()
            ->where('id', '<>', $user->getKey())
            ->where('is_active', true)
            ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'roles.manage'))
            ->exists();

        if (! $anotherManagerExists && $user->hasPermissionTo('roles.manage')) {
            throw ValidationException::withMessages([
                'role_ids' => 'At least one active account must keep role-management access.',
            ]);
        }
    }

    private function revokeOtherTokens(User $user, User $actor): void
    {
        $currentToken = $user->is($actor) ? $user->currentAccessToken() : null;
        if ($currentToken instanceof PersonalAccessToken) {
            $user->tokens()->where('id', '<>', $currentToken->getKey())->delete();
        } else {
            $user->tokens()->delete();
        }
    }

    /** @param list<int> $roleIds */
    private function authorizeRoleAssignment(User $actor, array $roleIds): void
    {
        $sensitivePermissions = [
            'users.manage',
            'roles.manage',
            'settings.manage',
            'finance.view',
            'employees.salary.view',
            'employees.salary.manage',
            'inventory.rates.view',
            'inventory.rates.manage',
        ];
        $assignsSensitiveAccess = Role::query()
            ->whereKey($roleIds)
            ->whereHas('permissions', fn ($query) => $query->whereIn('slug', $sensitivePermissions))
            ->exists();

        if ($assignsSensitiveAccess && ! $actor->hasPermissionTo('roles.manage')) {
            abort(403, 'Role-management permission is required to assign privileged access.');
        }
    }
}
