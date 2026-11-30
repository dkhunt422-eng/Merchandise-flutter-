<?php

namespace App\Services;

use App\Models\AppNotification;
use App\Models\Employee;
use App\Models\InventoryItem;
use App\Models\ProductionJob;
use App\Models\ProductionJobItem;
use App\Models\ProductionJobStage;
use App\Models\ProductionStatusHistory;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class ProductionService
{
    public function __construct(private readonly InventoryService $inventory)
    {
    }

    public function create(User $actor, array $attributes): ProductionJob
    {
        return DB::transaction(function () use ($actor, $attributes): ProductionJob {
            $employeeIds = $attributes['employee_ids'] ?? [];
            $stageNames = $attributes['stages'] ?? [];
            unset($attributes['employee_ids'], $attributes['stages']);

            InventoryItem::query()->lockForUpdate()->findOrFail($attributes['finished_item_id']);
            $this->lockActiveEmployees($employeeIds);

            $job = ProductionJob::query()->create([
                ...$attributes,
                'status' => 'planned',
                'created_by' => $actor->getKey(),
            ]);
            $this->recordStatus($job, null, 'planned', $actor, 'Job created.');

            foreach ($employeeIds as $employeeId) {
                $job->assignments()->create([
                    'employee_id' => $employeeId,
                    'assigned_by' => $actor->getKey(),
                    'assigned_at' => now(),
                ]);
            }

            foreach (array_values($stageNames) as $position => $name) {
                $job->stages()->create(['name' => $name, 'position' => $position + 1]);
            }

            $this->notifyAssignedEmployees(
                $actor,
                $employeeIds,
                'Production job assigned',
                'You were assigned to production job '.$job->job_number.' ('.$job->product_name.').',
            );

            return $this->loadJob($job);
        });
    }

    public function update(ProductionJob $job, User $actor, array $attributes): ProductionJob
    {
        return DB::transaction(function () use ($job, $actor, $attributes): ProductionJob {
            $locked = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            if ($locked->status !== 'planned') {
                abort(409, 'Job details can only be edited before production starts.');
            }

            $employeeIds = $attributes['employee_ids'] ?? null;
            $stageNames = $attributes['stages'] ?? null;
            unset($attributes['employee_ids'], $attributes['stages']);
            InventoryItem::query()->lockForUpdate()->findOrFail($attributes['finished_item_id']);
            if ($employeeIds !== null) {
                $this->lockActiveEmployees($employeeIds);
            }
            $locked->update($attributes);
            if ($employeeIds !== null) {
                $previousEmployeeIds = $locked->assignments()->pluck('employee_id')->map(fn ($id) => (int) $id)->all();
                $locked->assignments()->delete();
                foreach ($employeeIds as $employeeId) {
                    $locked->assignments()->create([
                        'employee_id' => $employeeId,
                        'assigned_by' => $actor->getKey(),
                        'assigned_at' => now(),
                    ]);
                }
                $newEmployeeIds = array_values(array_diff(
                    array_map('intval', $employeeIds),
                    $previousEmployeeIds,
                ));
                $this->notifyAssignedEmployees(
                    $actor,
                    $newEmployeeIds,
                    'Production job assigned',
                    'You were assigned to production job '.$locked->job_number.' ('.$locked->product_name.').',
                );
            }
            if ($stageNames !== null) {
                ProductionJobStage::query()->where('production_job_id', $locked->getKey())->delete();
                foreach (array_values($stageNames) as $position => $name) {
                    $locked->stages()->create(['name' => $name, 'position' => $position + 1]);
                }
            }

            return $this->loadJob($locked->refresh());
        });
    }

    public function archive(ProductionJob $job): void
    {
        DB::transaction(function () use ($job): void {
            $locked = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            if ($locked->status !== 'planned' || $locked->materials()->exists()) {
                abort(409, 'Only planned jobs without allocated material can be archived.');
            }
            $locked->delete();
        });
    }

    public function allocateMaterial(ProductionJob $job, User $actor, array $attributes): ProductionJobItem
    {
        return DB::transaction(function () use ($job, $actor, $attributes): ProductionJobItem {
            $lockedJob = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            if (! in_array($lockedJob->status, ['planned', 'in_progress'], true)) {
                abort(409, 'Materials can only be allocated to planned or active jobs.');
            }

            $itemId = (int) $attributes['inventory_item_id'];
            if ($itemId === (int) $lockedJob->finished_item_id) {
                throw ValidationException::withMessages([
                    'inventory_item_id' => ['The finished product cannot also be allocated as its own material.'],
                ]);
            }
            $quantity = (string) $attributes['quantity'];
            $weight = (string) $attributes['net_weight_g'];
            if ($this->isZero($quantity) && $this->isZero($weight)) {
                throw ValidationException::withMessages([
                    'quantity' => ['Enter a non-zero quantity or net weight.'],
                ]);
            }

            $item = InventoryItem::query()->lockForUpdate()->findOrFail($itemId);
            $this->inventory->adjust($item, $actor, [
                'quantity_delta' => $this->negative($quantity),
                'net_weight_delta_g' => $this->negative($weight),
                'reference_type' => 'production_job',
                'reference_id' => $lockedJob->getKey(),
                'reference_code' => $lockedJob->job_number,
                'notes' => trim($attributes['notes']),
            ], 'production_issue');

            $line = $lockedJob->materials()
                ->where('inventory_item_id', $itemId)
                ->lockForUpdate()
                ->first();
            if ($line === null) {
                $line = $lockedJob->materials()->create([
                    'inventory_item_id' => $itemId,
                    'issued_quantity' => $quantity,
                    'issued_net_weight_g' => $weight,
                ]);
            } else {
                $line->update([
                    'issued_quantity' => $this->add($line->issued_quantity, $quantity, 14, 3),
                    'issued_net_weight_g' => $this->add($line->issued_net_weight_g, $weight, 16, 3),
                ]);
            }

            return $line->load('inventoryItem');
        });
    }

    public function recordMaterialUse(
        ProductionJob $job,
        ProductionJobItem $line,
        array $attributes,
    ): ProductionJobItem {
        return DB::transaction(function () use ($job, $line, $attributes): ProductionJobItem {
            $lockedJob = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            if (! in_array($lockedJob->status, ['in_progress', 'quality_check'], true)) {
                abort(409, 'Material consumption can only be recorded on active jobs.');
            }
            $lockedLine = ProductionJobItem::query()
                ->where('production_job_id', $lockedJob->getKey())
                ->lockForUpdate()
                ->findOrFail($line->getKey());

            $quantity = (string) $attributes['consumed_quantity'];
            $weight = (string) $attributes['consumed_net_weight_g'];
            $maxQuantity = $this->subtract($lockedLine->issued_quantity, $lockedLine->returned_quantity, 14, 3);
            $maxWeight = $this->subtract($lockedLine->issued_net_weight_g, $lockedLine->returned_net_weight_g, 16, 3);

            if (! $this->lessThanOrEqual($lockedLine->consumed_quantity, $quantity, 14, 3)
                || ! $this->lessThanOrEqual($quantity, $maxQuantity, 14, 3)) {
                throw ValidationException::withMessages([
                    'consumed_quantity' => ['Consumption must be at least the previously recorded amount and cannot exceed issued stock.'],
                ]);
            }
            if (! $this->lessThanOrEqual($lockedLine->consumed_net_weight_g, $weight, 16, 3)
                || ! $this->lessThanOrEqual($weight, $maxWeight, 16, 3)) {
                throw ValidationException::withMessages([
                    'consumed_net_weight_g' => ['Consumed weight must be at least the prior amount and cannot exceed issued stock.'],
                ]);
            }

            $lockedLine->update([
                'consumed_quantity' => $quantity,
                'consumed_net_weight_g' => $weight,
            ]);

            return $lockedLine->load('inventoryItem');
        });
    }

    public function transition(ProductionJob $job, User $actor, string $nextStatus, ?string $notes): ProductionJob
    {
        return DB::transaction(function () use ($job, $actor, $nextStatus, $notes): ProductionJob {
            $locked = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            $allowed = match ($locked->status) {
                'planned' => ['in_progress', 'cancelled'],
                'in_progress' => ['quality_check', 'cancelled'],
                'quality_check' => ['in_progress', 'cancelled'],
                default => [],
            };
            if (! in_array($nextStatus, $allowed, true)) {
                abort(409, 'The requested production status transition is not allowed.');
            }
            if ($nextStatus === 'quality_check'
                && $locked->stages()->exists()
                && $locked->stages()->where('status', '<>', 'completed')->exists()) {
                throw ValidationException::withMessages([
                    'status' => ['Complete every production stage before moving this job to quality check.'],
                ]);
            }

            if ($nextStatus === 'cancelled') {
                $this->returnUnconsumed($locked, $actor, 'Production job cancelled.');
            }
            if ($nextStatus === 'in_progress' && $locked->started_at === null) {
                $locked->started_at = now();
            }
            $previous = $locked->status;
            $locked->status = $nextStatus;
            $locked->save();
            $this->recordStatus($locked, $previous, $nextStatus, $actor, $notes);
            $this->notifyAssignedEmployees(
                $actor,
                $locked->assignments()->pluck('employee_id')->map(fn ($id) => (int) $id)->all(),
                'Production job status updated',
                'Production job '.$locked->job_number.' changed to '.str_replace('_', ' ', $nextStatus).'.',
            );

            return $this->loadJob($locked);
        });
    }

    public function updateStage(
        ProductionJob $job,
        ProductionJobStage $stage,
        User $actor,
        string $status,
        ?string $notes,
    ): ProductionJobStage {
        return DB::transaction(function () use ($job, $stage, $actor, $status, $notes): ProductionJobStage {
            $lockedJob = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            if ($lockedJob->status !== 'in_progress') {
                abort(409, 'Stages can only change while production is in progress.');
            }
            $lockedStage = ProductionJobStage::query()
                ->where('production_job_id', $lockedJob->getKey())
                ->lockForUpdate()
                ->findOrFail($stage->getKey());
            $allowed = match ($lockedStage->status) {
                'pending' => ['in_progress', 'blocked'],
                'in_progress' => ['completed', 'blocked'],
                'blocked' => ['in_progress'],
                'completed' => ['in_progress'],
                default => [],
            };
            if (! in_array($status, $allowed, true)) {
                abort(409, 'The requested stage transition is not allowed.');
            }
            $lockedStage->status = $status;
            $lockedStage->notes = $notes;
            $lockedStage->started_at ??= $status === 'in_progress' ? now() : null;
            $lockedStage->completed_at = $status === 'completed' ? now() : null;
            $lockedStage->save();

            if (in_array($status, ['blocked', 'completed'], true)) {
                $title = $status === 'blocked' ? 'Production stage blocked' : 'Production stage completed';
                $this->notifyAssignedEmployees(
                    $actor,
                    $lockedJob->assignments()->pluck('employee_id')->map(fn ($id) => (int) $id)->all(),
                    $title,
                    'Stage '.$lockedStage->name.' on job '.$lockedJob->job_number.' is '.$status.'.',
                );
            }

            return $lockedStage;
        });
    }

    public function complete(ProductionJob $job, User $actor, array $attributes): ProductionJob
    {
        return DB::transaction(function () use ($job, $actor, $attributes): ProductionJob {
            $locked = ProductionJob::query()->lockForUpdate()->findOrFail($job->getKey());
            if ($locked->status !== 'quality_check') {
                abort(409, 'Move the job to quality check before completing it.');
            }
            if ($locked->finished_item_id === null) {
                throw ValidationException::withMessages([
                    'finished_item_id' => ['Choose a finished inventory item before completing production.'],
                ]);
            }
            if ($this->isZero((string) $attributes['actual_quantity'])
                && $this->isZero((string) $attributes['actual_net_weight_g'])) {
                throw ValidationException::withMessages([
                    'actual_quantity' => ['Record a non-zero finished quantity or weight.'],
                ]);
            }

            $materials = ProductionJobItem::query()
                ->where('production_job_id', $locked->getKey())
                ->lockForUpdate()
                ->get();
            $consumedWeight = (string) DB::table('production_job_items')
                ->where('production_job_id', $locked->getKey())
                ->selectRaw('COALESCE(SUM(consumed_net_weight_g), 0) as consumed_net_weight_g')
                ->value('consumed_net_weight_g');
            if ($materials->isEmpty() || $this->isZero($consumedWeight)) {
                throw ValidationException::withMessages([
                    'actual_net_weight_g' => ['Allocate and record consumed material before completing production.'],
                ]);
            }
            $outputAndWastage = $this->add(
                (string) $attributes['actual_net_weight_g'],
                (string) $attributes['wastage_weight_g'],
                16,
                3,
            );
            if (! $this->lessThanOrEqual($outputAndWastage, $consumedWeight, 16, 3)) {
                throw ValidationException::withMessages([
                    'actual_net_weight_g' => ['Finished net weight plus wastage cannot exceed the recorded consumed material weight.'],
                ]);
            }

            $this->returnUnconsumed($locked, $actor, 'Unused production material returned.');
            $finishedItem = InventoryItem::query()->lockForUpdate()->findOrFail($locked->finished_item_id);
            $this->inventory->adjust($finishedItem, $actor, [
                'quantity_delta' => (string) $attributes['actual_quantity'],
                'net_weight_delta_g' => (string) $attributes['actual_net_weight_g'],
                'reference_type' => 'production_job',
                'reference_id' => $locked->getKey(),
                'reference_code' => $locked->job_number,
                'notes' => $attributes['notes'] ?? 'Finished production output',
            ], 'production_output');

            $locked->actual_quantity = (string) $attributes['actual_quantity'];
            $locked->actual_net_weight_g = (string) $attributes['actual_net_weight_g'];
            $locked->wastage_weight_g = (string) $attributes['wastage_weight_g'];
            $locked->status = 'completed';
            $locked->completed_at = now();
            $locked->save();
            $this->recordStatus($locked, 'quality_check', 'completed', $actor, $attributes['notes'] ?? null);
            $this->notifyAssignedEmployees(
                $actor,
                $locked->assignments()->pluck('employee_id')->map(fn ($id) => (int) $id)->all(),
                'Production job completed',
                'Production job '.$locked->job_number.' has been completed.',
            );

            return $this->loadJob($locked);
        });
    }

    /** @param list<int|string> $employeeIds */
    private function notifyAssignedEmployees(
        User $actor,
        array $employeeIds,
        string $title,
        string $message,
    ): void {
        $employeeIds = array_values(array_unique(array_map('intval', $employeeIds)));
        if ($employeeIds === []) {
            return;
        }

        $userIds = Employee::query()
            ->whereIn('id', $employeeIds)
            ->where('employment_status', 'active')
            ->whereNotNull('user_id')
            ->pluck('user_id');
        if ($userIds->isEmpty()) {
            return;
        }

        $recipients = User::query()
            ->whereIn('id', $userIds)
            ->where('is_active', true)
            ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'notifications.view'))
            ->pluck('id');
        if ($recipients->isEmpty()) {
            return;
        }

        $now = now();
        AppNotification::query()->insert($recipients->map(fn ($recipientId) => [
            'user_id' => $recipientId,
            'title' => $title,
            'message' => $message,
            'type' => 'production',
            'created_by' => $actor->getKey(),
            'created_at' => $now,
            'updated_at' => $now,
        ])->all());
    }

    public function loadJob(ProductionJob $job): ProductionJob
    {
        return $job->load([
            'finishedItem',
            'materials.inventoryItem',
            'assignments.employee',
            'stages',
            'statusHistory',
        ]);
    }

    private function returnUnconsumed(ProductionJob $job, User $actor, string $reason): void
    {
        foreach ($job->materials()->lockForUpdate()->with('inventoryItem')->get() as $line) {
            $quantity = $this->subtract($line->issued_quantity, $line->consumed_quantity, 14, 3);
            $quantity = $this->subtract($quantity, $line->returned_quantity, 14, 3);
            $weight = $this->subtract($line->issued_net_weight_g, $line->consumed_net_weight_g, 16, 3);
            $weight = $this->subtract($weight, $line->returned_net_weight_g, 16, 3);
            if ($this->isZero($quantity) && $this->isZero($weight)) {
                continue;
            }

            $this->inventory->adjust($line->inventoryItem, $actor, [
                'quantity_delta' => $quantity,
                'net_weight_delta_g' => $weight,
                'reference_type' => 'production_job',
                'reference_id' => $job->getKey(),
                'reference_code' => $job->job_number,
                'notes' => $reason,
            ], 'production_return');
            $line->update([
                'returned_quantity' => $this->add($line->returned_quantity, $quantity, 14, 3),
                'returned_net_weight_g' => $this->add($line->returned_net_weight_g, $weight, 16, 3),
            ]);
        }
    }

    private function lockActiveEmployees(array $employeeIds): void
    {
        if ($employeeIds === []) {
            return;
        }
        $activeIds = Employee::query()
            ->whereIn('id', $employeeIds)
            ->where('employment_status', 'active')
            ->orderBy('id')
            ->lockForUpdate()
            ->pluck('id')
            ->map(fn ($id) => (int) $id)
            ->all();

        if (count($activeIds) !== count(array_unique($employeeIds))) {
            throw ValidationException::withMessages([
                'employee_ids' => ['Every assigned employee must be an active employee record.'],
            ]);
        }
    }

    private function recordStatus(
        ProductionJob $job,
        ?string $from,
        string $to,
        User $actor,
        ?string $notes,
    ): void {
        $job->statusHistory()->create([
            'from_status' => $from,
            'to_status' => $to,
            'changed_by' => $actor->getKey(),
            'notes' => $notes,
        ]);
    }

    private function negative(string $value): string
    {
        $value = trim($value);

        return str_starts_with($value, '-') ? $value : '-'.$value;
    }

    private function isZero(string $value): bool
    {
        return preg_match('/^[+-]?0*(?:\.0*)?$/D', trim($value)) === 1;
    }

    private function lessThanOrEqual(string $left, string $right, int $precision, int $scale): bool
    {
        $row = DB::selectOne(
            "SELECT CAST(? AS DECIMAL({$precision}, {$scale})) <= CAST(? AS DECIMAL({$precision}, {$scale})) AS value",
            [$left, $right],
        );

        return (int) $row->value === 1;
    }

    private function subtract(string $left, string $right, int $precision, int $scale): string
    {
        $row = DB::selectOne(
            "SELECT CAST(CAST(? AS DECIMAL({$precision}, {$scale})) - CAST(? AS DECIMAL({$precision}, {$scale})) AS DECIMAL({$precision}, {$scale})) AS value",
            [$left, $right],
        );

        return (string) $row->value;
    }

    private function add(string $left, string $right, int $precision, int $scale): string
    {
        $row = DB::selectOne(
            "SELECT CAST(CAST(? AS DECIMAL({$precision}, {$scale})) + CAST(? AS DECIMAL({$precision}, {$scale})) AS DECIMAL({$precision}, {$scale})) AS value",
            [$left, $right],
        );

        return (string) $row->value;
    }
}
