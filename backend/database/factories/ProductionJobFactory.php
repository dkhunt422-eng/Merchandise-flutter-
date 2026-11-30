<?php

namespace Database\Factories;

use App\Models\ProductionJob;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<ProductionJob> */
class ProductionJobFactory extends Factory
{
    protected $model = ProductionJob::class;

    public function definition(): array
    {
        return [
            'job_number' => fake()->unique()->bothify('JOB-######'),
            'product_name' => fake()->randomElement(['Silver chain', 'Silver anklet', 'Silver ring']),
            'finished_item_id' => null,
            'target_quantity' => '1.000',
            'target_net_weight_g' => '100.000',
            'actual_quantity' => '0.000',
            'actual_net_weight_g' => '0.000',
            'wastage_weight_g' => '0.000',
            'status' => 'planned',
            'priority' => 'normal',
            'due_date' => now()->addDays(7)->toDateString(),
            'started_at' => null,
            'completed_at' => null,
            'created_by' => null,
            'notes' => null,
        ];
    }
}
