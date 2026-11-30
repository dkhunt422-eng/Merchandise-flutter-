<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class CustomerPayment extends Model
{
    protected $fillable = [
        'sales_bill_id', 'amount', 'payment_method', 'reference', 'received_at', 'received_by', 'notes',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'received_at' => 'immutable_datetime',
        ];
    }

    public function bill(): BelongsTo
    {
        return $this->belongsTo(SalesBill::class, 'sales_bill_id');
    }

    public function receiver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'received_by');
    }
}
