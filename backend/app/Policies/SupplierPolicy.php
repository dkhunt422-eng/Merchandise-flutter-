<?php

namespace App\Policies;

use App\Models\Supplier;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class SupplierPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'suppliers.view'); }
    public function view(User $user, Supplier $supplier): bool { return $this->allows($user, 'suppliers.view'); }
    public function create(User $user): bool { return $this->allows($user, 'suppliers.create'); }
    public function update(User $user, Supplier $supplier): bool { return $this->allows($user, 'suppliers.update'); }
    public function delete(User $user, Supplier $supplier): bool { return $this->allows($user, 'suppliers.delete'); }
}
