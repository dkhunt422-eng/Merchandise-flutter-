<?php

namespace Database\Factories;

use App\Models\Customer;
use App\Models\SalesBill;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<SalesBill> */
class SalesBillFactory extends Factory
{
    protected $model = SalesBill::class;

    public function definition(): array
    {
        return [
            'bill_number' => fake()->unique()->bothify('INV-######'),
            'customer_id' => Customer::factory(),
            'billed_at' => now()->toDateString(),
            'due_date' => now()->addDays(7)->toDateString(),
            'subtotal' => '0.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '0.00',
            'paid_amount' => '0.00',
            'status' => 'issued',
            'created_by' => null,
            'notes' => null,
        ];
    }
}
