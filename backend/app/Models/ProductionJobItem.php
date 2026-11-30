<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class ProductionJobItem extends Model
{
    protected $fillable = [
        'production_job_id', 'inventory_item_id', 'issued_quantity', 'issued_net_weight_g',
        'consumed_quantity', 'consumed_net_weight_g', 'returned_quantity', 'returned_net_weight_g',
    ];

    protected function casts(): array
    {
        return [
            'issued_quantity' => 'decimal:3',
            'issued_net_weight_g' => 'decimal:3',
            'consumed_quantity' => 'decimal:3',
            'consumed_net_weight_g' => 'decimal:3',
            'returned_quantity' => 'decimal:3',
            'returned_net_weight_g' => 'decimal:3',
        ];
    }

    public function job(): BelongsTo
    {
        return $this->belongsTo(ProductionJob::class, 'production_job_id');
    }

    public function inventoryItem(): BelongsTo
    {
        return $this->belongsTo(InventoryItem::class)->withTrashed();
    }
}
