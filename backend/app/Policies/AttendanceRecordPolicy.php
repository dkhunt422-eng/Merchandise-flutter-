<?php

namespace App\Policies;

use App\Models\AttendanceRecord;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class AttendanceRecordPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'attendance.view'); }
    public function create(User $user): bool { return $this->allows($user, 'attendance.manage'); }
}
