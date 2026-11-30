<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class SalesOrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'order_number' => $this->order_number,
            'customer_id' => $this->customer_id,
            'customer' => new CustomerResource($this->whenLoaded('customer')),
            'order_date' => $this->order_date?->toDateString(),
            'due_date' => $this->due_date?->toDateString(),
            'subtotal' => $this->subtotal,
            'discount_amount' => $this->discount_amount,
            'tax_percent' => $this->tax_percent,
            'tax_amount' => $this->tax_amount,
            'total_amount' => $this->total_amount,
            'status' => $this->status,
            'sales_bill_id' => $this->sales_bill_id,
            'invoice' => $this->whenLoaded('bill', fn () => $this->bill === null ? null : [
                'id' => $this->bill->id,
                'bill_number' => $this->bill->bill_number,
                'status' => $this->bill->status,
                'total_amount' => $this->bill->total_amount,
            ]),
            'items' => SalesOrderItemResource::collection($this->whenLoaded('items')),
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
