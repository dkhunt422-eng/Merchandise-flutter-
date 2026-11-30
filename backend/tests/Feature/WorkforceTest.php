<?php

namespace Tests\Feature;

use App\Models\AttendanceRecord;
use App\Models\AppNotification;
use App\Models\Employee;
use App\Models\LeaveRequest;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class WorkforceTest extends TestCase
{
    use RefreshDatabase;

    public function test_employee_permissions_protect_salary_and_support_directory_crud(): void
    {
        $manager = $this->userWithPermissions(['employees.view', 'employees.create', 'employees.update']);
        Sanctum::actingAs($manager);

        $this->postJson('/api/v1/employees', [
            'employee_code' => 'RS-001',
            'name' => 'Amit Sharma',
            'job_title' => 'Silversmith',
            'salary_amount' => '42000.00',
        ])->assertForbidden();

        $created = $this->postJson('/api/v1/employees', [
            'employee_code' => 'RS-001',
            'name' => 'Amit Sharma',
            'job_title' => 'Silversmith',
            'employment_status' => 'active',
        ])->assertCreated()
            ->assertJsonMissingPath('data.salary_amount');
        $id = $created->json('data.id');

        $this->putJson("/api/v1/employees/{$id}", [
            'employee_code' => 'RS-001',
            'name' => 'Amit Sharma',
            'salary_amount' => null,
        ])->assertForbidden();
        $this->putJson("/api/v1/employees/{$id}", [
            'employee_code' => 'RS-001',
            'name' => 'Amit Sharma',
            'salary_frequency' => 'annual',
        ])->assertForbidden();

        $payroll = $this->userWithPermissions([
            'employees.view', 'employees.create', 'employees.update',
            'employees.salary.manage', 'employees.salary.view',
        ]);
        Sanctum::actingAs($payroll);
        $this->putJson("/api/v1/employees/{$id}", [
            'employee_code' => 'RS-001',
            'name' => 'Amit Sharma',
            'job_title' => 'Master Silversmith',
            'employment_status' => 'active',
            'salary_amount' => '42000.00',
            'salary_frequency' => 'monthly',
        ])->assertOk()
            ->assertJsonPath('data.salary_amount', '42000.00');
    }

    public function test_attendance_upserts_one_record_per_employee_and_day(): void
    {
        $user = $this->userWithPermissions(['attendance.view', 'attendance.manage']);
        Sanctum::actingAs($user);
        $employee = Employee::query()->create([
            'employee_code' => 'RS-ATT-001',
            'name' => 'Suresh Kumar',
        ]);

        $payload = [
            'employee_id' => $employee->id,
            'attendance_date' => '2026-10-10',
            'status' => 'present',
            'check_in_at' => '09:00',
        ];
        $this->postJson('/api/v1/attendance', $payload)->assertOk()
            ->assertJsonPath('data.status', 'present');
        $this->postJson('/api/v1/attendance', [...$payload, 'status' => 'late', 'check_in_at' => '09:25'])
            ->assertOk()->assertJsonPath('data.status', 'late');

        $this->assertSame(1, AttendanceRecord::query()->count());
        $this->getJson('/api/v1/attendance?date=2026-10-10')
            ->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_leave_requests_are_own_profile_only_and_cannot_overlap(): void
    {
        $employeeUser = $this->userWithPermissions(['leaves.view', 'leaves.apply']);
        $employee = Employee::query()->create([
            'user_id' => $employeeUser->id,
            'employee_code' => 'RS-LEAVE-001',
            'name' => 'Vikram Singh',
        ]);
        Sanctum::actingAs($employeeUser);

        $payload = [
            'leave_type' => 'sick',
            'start_date' => '2026-11-02',
            'end_date' => '2026-11-03',
            'reason' => 'Medical appointment and recovery',
        ];
        $this->postJson('/api/v1/leaves', $payload)->assertCreated()
            ->assertJsonPath('data.employee_id', $employee->id)
            ->assertJsonPath('data.status', 'pending');
        $this->postJson('/api/v1/leaves', [...$payload, 'start_date' => '2026-11-03', 'end_date' => '2026-11-04'])
            ->assertUnprocessable();
        $this->getJson('/api/v1/leaves')->assertOk()->assertJsonCount(1, 'data');

        $otherEmployee = Employee::query()->create([
            'employee_code' => 'RS-LEAVE-002',
            'name' => 'Rahul Verma',
        ]);
        $this->postJson('/api/v1/leaves', [...$payload, 'employee_id' => $otherEmployee->id])
            ->assertForbidden();

        $reviewer = $this->userWithPermissions(['leaves.view', 'leaves.approve']);
        Sanctum::actingAs($reviewer);
        $leave = LeaveRequest::query()->firstOrFail();
        $this->postJson("/api/v1/leaves/{$leave->id}/reject", [])->assertUnprocessable()
            ->assertJsonValidationErrors('reviewer_notes');
        $this->postJson("/api/v1/leaves/{$leave->id}/approve", ['reviewer_notes' => 'Coverage arranged.'])
            ->assertOk()->assertJsonPath('data.status', 'approved');
        $this->postJson("/api/v1/leaves/{$leave->id}/approve", [])->assertStatus(409);
    }

    public function test_leave_submission_and_review_notify_approvers_and_linked_employee(): void
    {
        $employeeUser = $this->userWithPermissions([
            'leaves.view', 'leaves.apply', 'notifications.view',
        ]);
        $reviewer = $this->userWithPermissions([
            'leaves.view', 'leaves.approve', 'notifications.view',
        ]);
        $employee = Employee::query()->create([
            'user_id' => $employeeUser->id,
            'employee_code' => 'RS-LEAVE-NOTICE-001',
            'name' => 'Vikram Singh',
        ]);

        Sanctum::actingAs($employeeUser);
        $leaveId = $this->postJson('/api/v1/leaves', [
            'leave_type' => 'personal',
            'start_date' => '2026-12-01',
            'end_date' => '2026-12-02',
            'reason' => 'Personal appointment',
        ])->assertCreated()->json('data.id');

        $this->assertDatabaseHas('notifications', [
            'user_id' => $reviewer->id,
            'created_by' => $employeeUser->id,
            'type' => 'leave',
            'title' => 'Leave request pending review',
        ]);

        Sanctum::actingAs($reviewer);
        $this->getJson('/api/v1/notifications?status=unread')
            ->assertOk()
            ->assertJsonFragment(['title' => 'Leave request pending review']);
        $this->postJson("/api/v1/leaves/{$leaveId}/approve", [
            'reviewer_notes' => 'Coverage confirmed.',
        ])->assertOk()->assertJsonPath('data.status', 'approved');

        $this->assertDatabaseHas('notifications', [
            'user_id' => $employeeUser->id,
            'created_by' => $reviewer->id,
            'type' => 'leave',
            'title' => 'Leave request approved',
        ]);
        Sanctum::actingAs($employeeUser);
        $this->getJson('/api/v1/notifications?status=unread')
            ->assertOk()
            ->assertJsonFragment(['title' => 'Leave request approved']);
        $this->assertSame(2, AppNotification::query()->where('type', 'leave')->count());
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Workforce User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create([
            'name' => 'Workforce Role '.uniqid(),
            'slug' => 'workforce-'.uniqid(),
        ]);

        foreach ($permissionSlugs as $slug) {
            $permission = Permission::query()->firstOrCreate(
                ['slug' => $slug],
                ['name' => $slug, 'module' => explode('.', $slug, 2)[0]],
            );
            $role->permissions()->attach($permission->id);
        }
        $user->roles()->attach($role->id);

        return $user;
    }
}
