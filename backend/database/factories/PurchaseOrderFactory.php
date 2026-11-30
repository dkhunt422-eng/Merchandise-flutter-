<?php

namespace Database\Factories;

use App\Models\PurchaseOrder;
use App\Models\Supplier;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<PurchaseOrder> */
class PurchaseOrderFactory extends Factory
{
    protected $model = PurchaseOrder::class;

    public function definition(): array
    {
        return [
            'purchase_number' => fake()->unique()->bothify('PO-######'),
            'supplier_id' => Supplier::factory(),
            'purchased_at' => now()->toDateString(),
            'due_date' => now()->addDays(14)->toDateString(),
            'subtotal' => '0.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '0.00',
            'paid_amount' => '0.00',
            'status' => 'received',
            'created_by' => null,
            'notes' => null,
        ];
    }
}
