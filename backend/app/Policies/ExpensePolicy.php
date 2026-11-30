<?php

namespace App\Policies;

use App\Models\Expense;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class ExpensePolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'expenses.view'); }
    public function view(User $user, Expense $expense): bool { return $this->allows($user, 'expenses.view'); }
    public function create(User $user): bool { return $this->allows($user, 'expenses.manage'); }
    public function update(User $user, Expense $expense): bool { return $this->allows($user, 'expenses.manage'); }
    public function delete(User $user, Expense $expense): bool { return $this->allows($user, 'expenses.manage'); }
}
