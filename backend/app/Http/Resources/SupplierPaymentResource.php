<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SupplierPaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'amount' => $this->amount,
            'payment_method' => $this->payment_method,
            'reference' => $this->reference,
            'paid_at' => $this->paid_at?->toISOString(),
            'payer' => $this->whenLoaded('payer', fn () => [
                'id' => $this->payer?->id,
                'name' => $this->payer?->name,
            ]),
            'notes' => $this->notes,
        ];
    }
}
