<?php

namespace App\Policies;

use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class UserPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'users.view', 'users.manage'); }
    public function view(User $user, User $managedUser): bool { return $this->allows($user, 'users.view', 'users.manage'); }
    public function create(User $user): bool { return $this->allows($user, 'users.manage'); }
    public function update(User $user, User $managedUser): bool { return $this->allows($user, 'users.manage'); }
    public function delete(User $user, User $managedUser): bool { return $this->allows($user, 'users.manage'); }
}
