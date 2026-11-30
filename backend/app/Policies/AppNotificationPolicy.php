<?php

namespace App\Policies;

use App\Models\AppNotification;
use App\Models\User;
use App\Policies\Concerns\ChecksPermissions;

class AppNotificationPolicy
{
    use ChecksPermissions;

    public function viewAny(User $user): bool { return $this->allows($user, 'notifications.view'); }
    public function create(User $user): bool { return $this->allows($user, 'notifications.manage'); }
    public function read(User $user, AppNotification $notification): bool
    {
        return $this->allows($user, 'notifications.view')
            && AppNotification::query()
                ->visibleTo($user)
                ->whereKey($notification->getKey())
                ->exists();
    }
    public function dismiss(User $user, AppNotification $notification): bool
    {
        return $this->read($user, $notification);
    }
}
