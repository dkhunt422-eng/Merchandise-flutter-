<?php

namespace Database\Factories;

use App\Models\Expense;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Expense> */
class ExpenseFactory extends Factory
{
    protected $model = Expense::class;

    public function definition(): array
    {
        return [
            'expense_date' => now()->toDateString(),
            'category' => fake()->randomElement(['utilities', 'supplies', 'maintenance']),
            'description' => fake()->sentence(),
            'amount' => fake()->numberBetween(10, 5000).'.00',
            'payment_method' => fake()->randomElement(['cash', 'bank', 'upi', 'card', 'cheque', 'other']),
            'reference' => null,
            'created_by' => null,
            'notes' => null,
        ];
    }
}
