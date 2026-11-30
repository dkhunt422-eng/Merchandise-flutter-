<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class ProductionJob extends Model
{
    use HasFactory;
    use SoftDeletes;

    protected $fillable = [
        'job_number', 'product_name', 'finished_item_id', 'target_quantity', 'target_net_weight_g',
        'actual_quantity', 'actual_net_weight_g', 'wastage_weight_g', 'status', 'priority',
        'due_date', 'created_by', 'notes',
    ];

    protected function casts(): array
    {
        return [
            'target_quantity' => 'decimal:3',
            'target_net_weight_g' => 'decimal:3',
            'actual_quantity' => 'decimal:3',
            'actual_net_weight_g' => 'decimal:3',
            'wastage_weight_g' => 'decimal:3',
            'due_date' => 'date',
            'started_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
    }

    public function finishedItem(): BelongsTo
    {
        return $this->belongsTo(InventoryItem::class, 'finished_item_id')->withTrashed();
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function materials(): HasMany
    {
        return $this->hasMany(ProductionJobItem::class);
    }

    public function assignments(): HasMany
    {
        return $this->hasMany(ProductionAssignment::class);
    }

    public function stages(): HasMany
    {
        return $this->hasMany(ProductionJobStage::class)->orderBy('position');
    }

    public function statusHistory(): HasMany
    {
        return $this->hasMany(ProductionStatusHistory::class)->latest('id');
    }

    public function scopeSearch(Builder $query, ?string $term): Builder
    {
        if ($term === null || trim($term) === '') {
            return $query;
        }

        $like = '%'.trim($term).'%';

        return $query->where(fn (Builder $query) => $query
            ->where('job_number', 'like', $like)
            ->orWhere('product_name', 'like', $like));
    }
}
