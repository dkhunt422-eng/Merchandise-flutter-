<?php

namespace App\Policies;

use App\Models\Employee;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class EmployeePolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'employees.view'); }
    public function view(User $user, Employee $employee): bool { return $this->allows($user, 'employees.view'); }
    public function create(User $user): bool { return $this->allows($user, 'employees.create'); }
    public function update(User $user, Employee $employee): bool { return $this->allows($user, 'employees.update'); }
    public function delete(User $user, Employee $employee): bool { return $this->allows($user, 'employees.delete'); }
}
