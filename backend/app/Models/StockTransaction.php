<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class StockTransaction extends Model
{
    protected $fillable = [
        'inventory_item_id',
        'user_id',
        'type',
        'quantity_delta',
        'net_weight_delta_g',
        'unit_rate',
        'reference_type',
        'reference_id',
        'reference_code',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'quantity_delta' => 'decimal:3',
            'net_weight_delta_g' => 'decimal:3',
            'unit_rate' => 'decimal:2',
        ];
    }

    public function item(): BelongsTo
    {
        return $this->belongsTo(InventoryItem::class, 'inventory_item_id');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
