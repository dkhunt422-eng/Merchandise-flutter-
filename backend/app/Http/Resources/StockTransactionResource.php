<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class StockTransactionResource extends JsonResource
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
            'type' => $this->type,
            'quantity_delta' => $this->quantity_delta,
            'net_weight_delta_g' => $this->net_weight_delta_g,
            'unit_rate' => $this->when($canViewRates, $this->unit_rate),
            'reference_code' => $this->reference_code,
            'notes' => $this->notes,
            'user' => $this->whenLoaded('user', fn () => $this->user === null ? null : [
                'id' => $this->user->id,
                'name' => $this->user->name,
            ]),
            'created_at' => $this->created_at,
        ];
    }
}
