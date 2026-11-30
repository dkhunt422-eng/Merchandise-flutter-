<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PurchaseOrderItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'inventory_item_id' => $this->inventory_item_id,
            'item_name' => $this->item_name,
            'sku' => $this->sku,
            'unit' => $this->inventoryItem?->unit ?? 'piece',
            'quantity' => $this->quantity,
            'gross_weight_g' => $this->gross_weight_g,
            'net_weight_g' => $this->net_weight_g,
            'unit_rate' => $this->unit_rate,
            'making_charge' => $this->making_charge,
            'line_total' => $this->line_total,
        ];
    }
}
