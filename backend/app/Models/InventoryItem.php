<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class InventoryItem extends Model
{
    use HasFactory;
    use SoftDeletes;

    protected $fillable = [
        'category_id',
        'sku',
        'name',
        'material_type',
        'purity_percent',
        'unit',
        'gross_weight_g',
        'net_weight_g',
        'quantity_on_hand',
        'net_weight_on_hand_g',
        'reorder_level',
        'purchase_rate',
        'sale_rate',
        'making_charge',
        'wastage_percent',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'purity_percent' => 'decimal:3',
            'gross_weight_g' => 'decimal:3',
            'net_weight_g' => 'decimal:3',
            'quantity_on_hand' => 'decimal:3',
            'net_weight_on_hand_g' => 'decimal:3',
            'reorder_level' => 'decimal:3',
            'purchase_rate' => 'decimal:2',
            'sale_rate' => 'decimal:2',
            'making_charge' => 'decimal:2',
            'wastage_percent' => 'decimal:3',
        ];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(InventoryCategory::class, 'category_id');
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(StockTransaction::class);
    }

    public function scopeSearch(Builder $query, ?string $search): Builder
    {
        if ($search === null || trim($search) === '') {
            return $query;
        }

        $search = trim($search);

        return $query->where(function (Builder $query) use ($search): void {
            $query->where('name', 'like', "%{$search}%")
                ->orWhere('sku', 'like', "%{$search}%")
                ->orWhere('material_type', 'like', "%{$search}%");
        });
    }

    public function scopeLowStock(Builder $query): Builder
    {
        return $query->whereColumn('quantity_on_hand', '<=', 'reorder_level');
    }
}
