<?php

namespace App\Policies;

use App\Models\Role;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class RolePolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'roles.view', 'roles.manage', 'users.manage'); }
    public function view(User $user, Role $role): bool { return $this->allows($user, 'roles.view', 'roles.manage'); }
    public function create(User $user): bool { return $this->allows($user, 'roles.manage'); }
    public function update(User $user, Role $role): bool { return $this->allows($user, 'roles.manage'); }
    public function delete(User $user, Role $role): bool { return $this->allows($user, 'roles.manage'); }
}
