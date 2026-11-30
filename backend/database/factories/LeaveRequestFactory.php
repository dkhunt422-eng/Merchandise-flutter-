<?php

namespace Database\Factories;

use App\Models\Employee;
use App\Models\LeaveRequest;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<LeaveRequest> */
class LeaveRequestFactory extends Factory
{
    protected $model = LeaveRequest::class;

    public function definition(): array
    {
        $start = fake()->dateTimeBetween('+1 day', '+60 days');

        return [
            'employee_id' => Employee::factory(),
            'leave_type' => fake()->randomElement(['annual', 'sick', 'personal', 'unpaid', 'other']),
            'start_date' => $start->format('Y-m-d'),
            'end_date' => (clone $start)->modify('+1 day')->format('Y-m-d'),
            'reason' => fake()->sentence(),
            'status' => 'pending',
            'reviewed_by' => null,
            'reviewed_at' => null,
            'reviewer_notes' => null,
        ];
    }
}
