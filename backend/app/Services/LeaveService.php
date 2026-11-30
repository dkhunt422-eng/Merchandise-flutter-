<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\Employee;
use App\Models\LeaveRequest;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class LeaveService
{
    public function create(User $actor, array $attributes): LeaveRequest
    {
        $mayApplyForOthers = $actor->hasPermissionTo('leaves.approve');
        $employeeId = $attributes['employee_id'] ?? $actor->employee()->value('id');

        if ($employeeId === null) {
            throw ValidationException::withMessages([
                'employee_id' => ['Link an employee profile to this account before applying for leave.'],
            ]);
        }

        if (! $mayApplyForOthers && (int) $employeeId !== (int) $actor->employee()->value('id')) {
            abort(403, 'You can only apply for leave for your own employee profile.');
        }

        unset($attributes['employee_id']);

        return DB::transaction(function () use ($actor, $employeeId, $attributes): LeaveRequest {
            Employee::query()->lockForUpdate()->findOrFail($employeeId);
            $this->ensureNoOverlap((int) $employeeId, $attributes['start_date'], $attributes['end_date']);

            $leave = LeaveRequest::query()->create([
                ...$attributes,
                'employee_id' => $employeeId,
                'status' => 'pending',
            ])->load('employee');

            $this->notifyApprovers($actor, $leave);

            return $leave;
        });
    }

    public function updatePending(LeaveRequest $leave, User $actor, array $attributes): LeaveRequest
    {
        return DB::transaction(function () use ($leave, $actor, $attributes): LeaveRequest {
            $locked = LeaveRequest::query()->lockForUpdate()->findOrFail($leave->getKey());

            if ($locked->status !== 'pending') {
                abort(409, 'Only pending leave requests can be changed.');
            }

            Employee::query()->lockForUpdate()->findOrFail($locked->employee_id);

            if (! $actor->hasPermissionTo('leaves.approve')
                && (int) $locked->employee_id !== (int) $actor->employee()->value('id')) {
                abort(403, 'You can only change your own leave requests.');
            }

            $this->ensureNoOverlap(
                (int) $locked->employee_id,
                $attributes['start_date'],
                $attributes['end_date'],
                $locked->getKey(),
            );

            unset($attributes['employee_id']);
            $locked->fill($attributes)->save();

            return $locked->load('employee');
        });
    }

    public function review(LeaveRequest $leave, User $reviewer, string $status, ?string $notes): LeaveRequest
    {
        return DB::transaction(function () use ($leave, $reviewer, $status, $notes): LeaveRequest {
            $locked = LeaveRequest::query()->lockForUpdate()->findOrFail($leave->getKey());

            if ($locked->status !== 'pending') {
                abort(409, 'Only pending leave requests can be approved or rejected.');
            }

            $locked->forceFill([
                'status' => $status,
                'reviewed_by' => $reviewer->getKey(),
                'reviewed_at' => now(),
                'reviewer_notes' => $notes,
            ])->save();

            $locked->loadMissing('employee.user');
            $employeeUser = $locked->employee?->user;
            if ($employeeUser !== null
                && $employeeUser->is_active
                && $employeeUser->hasPermissionTo('notifications.view')) {
                AppNotification::query()->create([
                    'user_id' => $employeeUser->getKey(),
                    'title' => 'Leave request '.($status === 'approved' ? 'approved' : 'rejected'),
                    'message' => 'Your '.$locked->leave_type.' leave request for '
                        .$locked->start_date?->toDateString().' to '.$locked->end_date?->toDateString()
                        .' was '.$status.'.',
                    'type' => 'leave',
                    'created_by' => $reviewer->getKey(),
                ]);
            }

            return $locked->load(['employee', 'reviewer']);
        });
    }

    private function notifyApprovers(User $actor, LeaveRequest $leave): void
    {
        $recipients = User::query()
            ->where('is_active', true)
            ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'leaves.approve'))
            ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'notifications.view'))
            ->pluck('id');

        if ($recipients->isEmpty()) {
            return;
        }

        $now = now();
        $message = ($leave->employee?->name ?? 'An employee').' submitted a '
            .$leave->leave_type.' leave request for '
            .$leave->start_date?->toDateString().' to '.$leave->end_date?->toDateString().'.';

        AppNotification::query()->insert($recipients->map(fn ($recipientId) => [
            'user_id' => $recipientId,
            'title' => 'Leave request pending review',
            'message' => $message,
            'type' => 'leave',
            'created_by' => $actor->getKey(),
            'created_at' => $now,
            'updated_at' => $now,
        ])->all());
    }

    private function ensureNoOverlap(int $employeeId, string $start, string $end, ?int $exceptId = null): void
    {
        $overlaps = LeaveRequest::query()
            ->where('employee_id', $employeeId)
            ->whereIn('status', ['pending', 'approved'])
            ->whereDate('start_date', '<=', $end)
            ->whereDate('end_date', '>=', $start)
            ->when($exceptId !== null, fn ($query) => $query->where('id', '<>', $exceptId))
            ->exists();

        if ($overlaps) {
            throw ValidationException::withMessages([
                'start_date' => ['This employee already has a pending or approved request covering these dates.'],
            ]);
        }
    }
}
