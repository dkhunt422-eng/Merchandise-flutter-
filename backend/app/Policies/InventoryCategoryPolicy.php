<?php

namespace App\Policies;

use App\Models\InventoryCategory;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class InventoryCategoryPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'inventory.view'); }
    public function create(User $user): bool { return $this->allows($user, 'inventory.categories.manage'); }
    public function update(User $user, InventoryCategory $category): bool { return $this->allows($user, 'inventory.categories.manage'); }
    public function delete(User $user, InventoryCategory $category): bool { return $this->allows($user, 'inventory.categories.manage'); }
}
