<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class CustomerPaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'amount' => $this->amount,
            'payment_method' => $this->payment_method,
            'reference' => $this->reference,
            'received_at' => $this->received_at?->toISOString(),
            'receiver' => $this->whenLoaded('receiver', fn () => [
                'id' => $this->receiver?->id,
                'name' => $this->receiver?->name,
            ]),
            'notes' => $this->notes,
        ];
    }
}
