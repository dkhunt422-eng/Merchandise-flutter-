<?php

namespace Database\Factories;

use App\Models\Customer;
use App\Models\SalesOrder;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<SalesOrder> */
class SalesOrderFactory extends Factory
{
    protected $model = SalesOrder::class;

    public function definition(): array
    {
        return [
            'order_number' => fake()->unique()->bothify('SO-######'),
            'customer_id' => Customer::factory(),
            'order_date' => now()->toDateString(),
            'due_date' => now()->addDays(7)->toDateString(),
            'subtotal' => '0.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '0.00',
            'status' => 'draft',
            'sales_bill_id' => null,
            'created_by' => null,
            'notes' => null,
        ];
    }
}
