<?php

namespace App\Policies;

use App\Models\SalesBill;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class SalesBillPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'bills.view'); }
    public function view(User $user, SalesBill $bill): bool { return $this->allows($user, 'bills.view'); }
    public function create(User $user): bool { return $this->allows($user, 'bills.create'); }
    public function update(User $user, SalesBill $bill): bool { return $this->allows($user, 'bills.update'); }
    public function delete(User $user, SalesBill $bill): bool { return $this->allows($user, 'bills.update'); }
    public function receivePayment(User $user, SalesBill $bill): bool { return $this->allows($user, 'bills.pay'); }
}
