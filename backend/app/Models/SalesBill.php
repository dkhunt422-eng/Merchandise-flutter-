<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class SalesBill extends Model
{
    use HasFactory;
    use SoftDeletes;

    protected $fillable = [
        'bill_number', 'customer_id', 'billed_at', 'due_date', 'subtotal',
        'discount_amount', 'tax_percent', 'tax_amount', 'total_amount',
        'paid_amount', 'status', 'created_by', 'notes',
    ];

    protected function casts(): array
    {
        return [
            'billed_at' => 'date:Y-m-d',
            'due_date' => 'date:Y-m-d',
            'subtotal' => 'decimal:2',
            'discount_amount' => 'decimal:2',
            'tax_percent' => 'decimal:3',
            'tax_amount' => 'decimal:2',
            'total_amount' => 'decimal:2',
            'paid_amount' => 'decimal:2',
        ];
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(Customer::class)->withTrashed();
    }

    public function items(): HasMany
    {
        return $this->hasMany(SalesBillItem::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(CustomerPayment::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function scopeSearch(Builder $query, ?string $term): Builder
    {
        if ($term === null || trim($term) === '') {
            return $query;
        }

        $like = '%'.str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], trim($term)).'%';

        return $query->where(function (Builder $query) use ($like): void {
            $query->where('bill_number', 'like', $like)
                ->orWhereHas('customer', fn (Builder $customer) => $customer
                    ->where('name', 'like', $like)
                    ->orWhere('company_name', 'like', $like));
        });
    }
}
