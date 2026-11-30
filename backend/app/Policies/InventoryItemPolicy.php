<?php

namespace App\Policies;

use App\Models\InventoryItem;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class InventoryItemPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'inventory.view'); }
    public function view(User $user, InventoryItem $item): bool { return $this->allows($user, 'inventory.view'); }
    public function create(User $user): bool { return $this->allows($user, 'inventory.create'); }
    public function update(User $user, InventoryItem $item): bool { return $this->allows($user, 'inventory.update'); }
    public function delete(User $user, InventoryItem $item): bool { return $this->allows($user, 'inventory.delete'); }
    public function adjust(User $user, InventoryItem $item): bool { return $this->allows($user, 'inventory.adjust'); }
}
