<?php

namespace App\Policies;

use App\Models\PurchaseOrder;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class PurchaseOrderPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'purchases.view'); }
    public function view(User $user, PurchaseOrder $purchase): bool { return $this->allows($user, 'purchases.view'); }
    public function create(User $user): bool { return $this->allows($user, 'purchases.create'); }
    public function update(User $user, PurchaseOrder $purchase): bool { return $this->allows($user, 'purchases.update'); }
    public function delete(User $user, PurchaseOrder $purchase): bool { return $this->allows($user, 'purchases.update'); }
    public function placeOrder(User $user, PurchaseOrder $purchase): bool { return $this->allows($user, 'purchases.update'); }
    public function receive(User $user, PurchaseOrder $purchase): bool { return $this->allows($user, 'purchases.receive'); }
    public function pay(User $user, PurchaseOrder $purchase): bool { return $this->allows($user, 'purchases.pay'); }
}
