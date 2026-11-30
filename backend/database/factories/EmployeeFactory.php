<?php

namespace Database\Factories;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Employee> */
class EmployeeFactory extends Factory
{
    protected $model = Employee::class;

    public function definition(): array
    {
        return [
            'user_id' => null,
            'employee_code' => fake()->unique()->bothify('RS-EMP-#####'),
            'name' => fake()->name(),
            'email' => fake()->optional()->safeEmail(),
            'phone' => fake()->optional()->numerify('+91##########'),
            'job_title' => fake()->randomElement(['Silversmith', 'Quality Checker', 'Store Assistant']),
            'department' => fake()->randomElement(['Production', 'Inventory', 'Quality']),
            'employment_status' => 'active',
            'date_of_joining' => fake()->dateTimeBetween('-5 years', 'now')->format('Y-m-d'),
            'salary_amount' => null,
            'salary_frequency' => 'monthly',
            'address' => null,
            'emergency_contact_name' => null,
            'emergency_contact_phone' => null,
            'notes' => null,
        ];
    }
}
