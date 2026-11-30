<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class NotificationService
{
    public function create(User $actor, array $attributes): AppNotification
    {
        return AppNotification::query()->create([
            ...$attributes,
            'created_by' => $actor->getKey(),
        ]);
    }

    public function markRead(User $user, int $id): AppNotification
    {
        return DB::transaction(function () use ($user, $id): AppNotification {
            $notification = AppNotification::query()->visibleTo($user)->lockForUpdate()->findOrFail($id);
            $notification->read_at ??= now();
            $notification->save();

            return $notification;
        });
    }

    public function markAllRead(User $user): int
    {
        return AppNotification::query()
            ->visibleTo($user)
            ->whereNull('read_at')
            ->update(['read_at' => now(), 'updated_at' => now()]);
    }

    public function dismiss(User $user, int $id): void
    {
        $notification = AppNotification::query()->visibleTo($user)->findOrFail($id);
        $notification->dismissed_at = now();
        $notification->save();
    }

    public function clearRead(User $user): int
    {
        return AppNotification::query()
            ->visibleTo($user)
            ->whereNotNull('read_at')
            ->delete();
    }
}
