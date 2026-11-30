<?php

namespace App\Http\Resources;

use App\Support\FixedDecimal;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FinanceTransactionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->source_type.':'.$this->source_id,
            'source_type' => $this->source_type,
            'source_id' => (int) $this->source_id,
            'direction' => $this->direction,
            'occurred_at' => $this->occurred_at,
            'amount' => FixedDecimal::format($this->amount, 2),
            'payment_method' => $this->payment_method,
            'reference' => $this->reference,
            'description' => $this->description,
            'party_name' => $this->party_name,
            'category' => $this->category,
        ];
    }
}
