<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProductionJobResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'job_number' => $this->job_number,
            'product_name' => $this->product_name,
            'finished_item_id' => $this->finished_item_id,
            'finished_item' => $this->whenLoaded('finishedItem', fn () => $this->finishedItem === null ? null : [
                'id' => $this->finishedItem->id,
                'sku' => $this->finishedItem->sku,
                'name' => $this->finishedItem->name,
                'unit' => $this->finishedItem->unit,
            ]),
            'target_quantity' => $this->target_quantity,
            'target_net_weight_g' => $this->target_net_weight_g,
            'actual_quantity' => $this->actual_quantity,
            'actual_net_weight_g' => $this->actual_net_weight_g,
            'wastage_weight_g' => $this->wastage_weight_g,
            'status' => $this->status,
            'priority' => $this->priority,
            'due_date' => $this->due_date?->toDateString(),
            'started_at' => $this->started_at?->toISOString(),
            'completed_at' => $this->completed_at?->toISOString(),
            'notes' => $this->notes,
            'materials' => $this->whenLoaded('materials', fn () => $this->materials->map(fn ($line) => [
                'id' => $line->id,
                'inventory_item_id' => $line->inventory_item_id,
                'inventory_item' => $line->inventoryItem === null ? null : [
                    'id' => $line->inventoryItem->id,
                    'sku' => $line->inventoryItem->sku,
                    'name' => $line->inventoryItem->name,
                    'unit' => $line->inventoryItem->unit,
                ],
                'issued_quantity' => $line->issued_quantity,
                'issued_net_weight_g' => $line->issued_net_weight_g,
                'consumed_quantity' => $line->consumed_quantity,
                'consumed_net_weight_g' => $line->consumed_net_weight_g,
                'returned_quantity' => $line->returned_quantity,
                'returned_net_weight_g' => $line->returned_net_weight_g,
            ])->values()),
            'assignments' => $this->whenLoaded('assignments', fn () => $this->assignments->map(fn ($assignment) => [
                'id' => $assignment->id,
                'employee' => $assignment->employee === null ? null : [
                    'id' => $assignment->employee->id,
                    'employee_code' => $assignment->employee->employee_code,
                    'name' => $assignment->employee->name,
                    'job_title' => $assignment->employee->job_title,
                ],
                'assigned_at' => $assignment->assigned_at?->toISOString(),
            ])->values()),
            'stages' => $this->whenLoaded('stages', fn () => $this->stages->map(fn ($stage) => [
                'id' => $stage->id,
                'name' => $stage->name,
                'position' => $stage->position,
                'status' => $stage->status,
                'started_at' => $stage->started_at?->toISOString(),
                'completed_at' => $stage->completed_at?->toISOString(),
                'notes' => $stage->notes,
            ])->values()),
            'status_history' => $this->whenLoaded('statusHistory', fn () => $this->statusHistory->map(fn ($history) => [
                'from_status' => $history->from_status,
                'to_status' => $history->to_status,
                'notes' => $history->notes,
                'changed_at' => $history->created_at?->toISOString(),
            ])->values()),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
