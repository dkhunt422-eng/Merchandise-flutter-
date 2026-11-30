<?php

namespace App\Policies;

use App\Models\SalesOrder;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class SalesOrderPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'sales_orders.view'); }
    public function view(User $user, SalesOrder $order): bool { return $this->allows($user, 'sales_orders.view'); }
    public function create(User $user): bool { return $this->allows($user, 'sales_orders.create'); }
    public function update(User $user, SalesOrder $order): bool { return $this->allows($user, 'sales_orders.update'); }
    public function delete(User $user, SalesOrder $order): bool { return $this->allows($user, 'sales_orders.update'); }
    public function confirm(User $user, SalesOrder $order): bool { return $this->allows($user, 'sales_orders.confirm'); }
    public function cancel(User $user, SalesOrder $order): bool { return $this->allows($user, 'sales_orders.cancel'); }
    public function invoice(User $user, SalesOrder $order): bool
    {
        return $user->hasPermissionTo('sales_orders.invoice')
            && $user->hasPermissionTo('bills.create');
    }
}
