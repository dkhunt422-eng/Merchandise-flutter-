<?php

namespace Database\Factories;

use App\Models\AttendanceRecord;
use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<AttendanceRecord> */
class AttendanceRecordFactory extends Factory
{
    protected $model = AttendanceRecord::class;

    public function definition(): array
    {
        return [
            'employee_id' => Employee::factory(),
            'attendance_date' => fake()->date(),
            'status' => 'present',
            'check_in_at' => '09:00:00',
            'check_out_at' => '17:00:00',
            'marked_by' => null,
            'notes' => null,
        ];
    }
}
