<?php

namespace App\Http\Resources;

use App\Support\FixedDecimal;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PurchaseOrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'purchase_number' => $this->purchase_number,
            'supplier_id' => $this->supplier_id,
            'supplier' => new SupplierResource($this->whenLoaded('supplier')),
            'purchased_at' => $this->purchased_at?->toDateString(),
            'due_date' => $this->due_date?->toDateString(),
            'subtotal' => $this->subtotal,
            'discount_amount' => $this->discount_amount,
            'tax_percent' => $this->tax_percent,
            'tax_amount' => $this->tax_amount,
            'total_amount' => $this->total_amount,
            'paid_amount' => $this->paid_amount,
            'order_status' => $this->order_status,
            'payment_status' => match ($this->order_status) {
                'draft', 'ordered' => 'not_due',
                'cancelled' => 'void',
                default => $this->status === 'received' ? 'unpaid' : $this->status,
            },
            'balance_due' => FixedDecimal::format($this->balance_due ?? '0', 2),
            'status' => $this->status,
            'payments_count' => $this->whenCounted('payments'),
            'items' => PurchaseOrderItemResource::collection($this->whenLoaded('items')),
            'payments' => SupplierPaymentResource::collection($this->whenLoaded('payments')),
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
