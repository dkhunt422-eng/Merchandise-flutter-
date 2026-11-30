<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class InventoryItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();
        $user?->loadMissing('roles.permissions');
        $canViewRates = $user?->hasPermissionTo('inventory.rates.view')
            || $user?->hasPermissionTo('inventory.rates.manage')
            || $user?->hasPermissionTo('finance.view');

        return [
            'id' => $this->id,
            'category' => $this->whenLoaded('category', fn () => $this->category === null ? null : [
                'id' => $this->category->id,
                'name' => $this->category->name,
                'slug' => $this->category->slug,
            ]),
            'sku' => $this->sku,
            'name' => $this->name,
            'material_type' => $this->material_type,
            'purity_percent' => $this->purity_percent,
            'unit' => $this->unit,
            'gross_weight_g' => $this->gross_weight_g,
            'net_weight_g' => $this->net_weight_g,
            'quantity_on_hand' => $this->quantity_on_hand,
            'net_weight_on_hand_g' => $this->net_weight_on_hand_g,
            'reorder_level' => $this->reorder_level,
            'is_low_stock' => $this->quantity_on_hand <= $this->reorder_level,
            'purchase_rate' => $this->when($canViewRates, $this->purchase_rate),
            'sale_rate' => $this->when($canViewRates, $this->sale_rate),
            'making_charge' => $this->when($canViewRates, $this->making_charge),
            'wastage_percent' => $this->when($canViewRates, $this->wastage_percent),
            'notes' => $this->notes,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
