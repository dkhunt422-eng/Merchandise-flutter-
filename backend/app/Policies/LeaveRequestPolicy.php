<?php

namespace App\Policies;

use App\Models\LeaveRequest;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class LeaveRequestPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'leaves.view'); }
    public function create(User $user): bool { return $this->allows($user, 'leaves.apply'); }
    public function update(User $user, LeaveRequest $leave): bool
    {
        return $this->allows($user, 'leaves.apply')
            && ($this->allows($user, 'leaves.approve')
                || (int) $leave->employee?->user_id === (int) $user->getKey());
    }
    public function approve(User $user, LeaveRequest $leave): bool { return $this->allows($user, 'leaves.approve'); }
    public function reject(User $user, LeaveRequest $leave): bool { return $this->allows($user, 'leaves.approve'); }
}
