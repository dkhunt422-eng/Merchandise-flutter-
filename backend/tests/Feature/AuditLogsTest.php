<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuditLogsTest extends TestCase
{
    use RefreshDatabase;

    public function test_authenticated_successful_mutations_are_logged_and_searchable_by_authorized_users(): void
    {
        $user = $this->userWithPermissions(['customers.create', 'audit_logs.view']);
        Sanctum::actingAs($user);

        $created = $this->postJson('/api/v1/customers', [
            'name' => 'Anita Jewellers',
            'customer_type' => 'retail',
            'notes' => 'Walk-in account',
        ])->assertCreated();

        $this->assertDatabaseHas('audit_logs', [
            'user_id' => $user->id,
            'http_method' => 'POST',
            'event' => 'App\\Http\\Controllers\\Api\\CustomerController@store',
            'subject_type' => 'App\\Models\\Customer',
            'subject_id' => (string) $created->json('data.id'),
            'response_status' => 201,
        ]);

        $this->getJson('/api/v1/audit-logs?q=Anita')
            ->assertOk()
            ->assertJsonPath('data.0.actor.id', $user->id)
            ->assertJsonPath('data.0.payload.name', 'Anita Jewellers');
    }

    public function test_audit_payloads_redact_password_fields(): void
    {
        $user = User::query()->create([
            'name' => 'Password Audit User',
            'email' => 'audit-password@example.test',
            'password' => 'current password for audit test',
            'is_active' => true,
        ]);
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/change-password', [
            'current_password' => 'current password for audit test',
            'password' => 'a longer new password value',
            'password_confirmation' => 'a longer new password value',
        ])->assertOk();

        $log = AuditLog::query()->sole();
        $this->assertSame('[redacted]', $log->payload['current_password']);
        $this->assertSame('[redacted]', $log->payload['password']);
        $this->assertSame('[redacted]', $log->payload['password_confirmation']);
    }

    public function test_audit_logs_are_not_visible_without_the_audit_permission(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['customers.view']));

        $this->getJson('/api/v1/audit-logs')->assertForbidden();
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Audit User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'a valid password for tests',
            'is_active' => true,
        ]);
        $role = Role::query()->create([
            'name' => 'Audit Role '.uniqid(),
            'slug' => 'audit-'.uniqid(),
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
