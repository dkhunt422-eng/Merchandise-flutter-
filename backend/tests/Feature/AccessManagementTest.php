<?php

namespace Tests\Feature;

use App\Models\Employee;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AccessManagementTest extends TestCase
{
    use RefreshDatabase;

    public function test_managers_can_create_roles_and_users_and_link_an_employee_account(): void
    {
        $manager = $this->userWithPermissions([
            'users.view', 'users.manage', 'roles.view', 'roles.manage',
        ]);
        Sanctum::actingAs($manager);

        $inventoryPermission = Permission::query()->create([
            'name' => 'View Inventory',
            'slug' => 'inventory.view',
            'module' => 'inventory',
        ]);
        $roleId = $this->postJson('/api/v1/roles', [
            'name' => 'Stock Clerk',
            'slug' => 'stock-clerk',
            'description' => 'Read inventory only.',
            'permission_ids' => [$inventoryPermission->id],
        ])->assertCreated()
            ->assertJsonPath('data.slug', 'stock-clerk')
            ->assertJsonPath('data.permissions.0.slug', 'inventory.view')
            ->json('data.id');

        $employee = Employee::query()->create([
            'employee_code' => 'RS-ACCESS-001',
            'name' => 'Asha Rao',
        ]);
        $userId = $this->postJson('/api/v1/users', [
            'name' => 'Asha Rao',
            'email' => 'asha@example.test',
            'password' => 'change this password 123',
            'password_confirmation' => 'change this password 123',
            'role_ids' => [$roleId],
            'employee_id' => $employee->id,
        ])->assertCreated()
            ->assertJsonPath('data.is_active', true)
            ->assertJsonPath('data.roles.0.slug', 'stock-clerk')
            ->assertJsonPath('data.permissions.0', 'inventory.view')
            ->json('data.id');

        $this->assertDatabaseHas('employees', [
            'id' => $employee->id,
            'user_id' => $userId,
        ]);

        $this->getJson('/api/v1/users?q=asha&status=active')
            ->assertOk()->assertJsonPath('data.0.id', $userId);
        $this->putJson("/api/v1/users/{$userId}", [
            'is_active' => false,
            'employee_id' => null,
        ])->assertOk()->assertJsonPath('data.is_active', false);
        $this->assertDatabaseHas('employees', ['id' => $employee->id, 'user_id' => null]);
    }

    public function test_access_managers_cannot_remove_their_own_last_role_management_access(): void
    {
        $manager = $this->userWithPermissions([
            'users.view', 'users.manage', 'roles.view', 'roles.manage',
        ]);
        $readOnlyRole = Role::query()->create([
            'name' => 'Read Only',
            'slug' => 'read-only',
        ]);
        $readPermission = Permission::query()->create([
            'name' => 'View Inventory',
            'slug' => 'inventory.view',
            'module' => 'inventory',
        ]);
        $readOnlyRole->permissions()->attach($readPermission);
        Sanctum::actingAs($manager);

        $this->putJson("/api/v1/users/{$manager->id}", [
            'role_ids' => [$readOnlyRole->id],
        ])->assertUnprocessable();

        $this->getJson('/api/v1/users')->assertOk()->assertJsonCount(1, 'data');
        $this->assertTrue($manager->fresh()->hasPermissionTo('roles.manage'));
    }

    public function test_user_and_role_permissions_are_enforced_and_used_roles_cannot_be_deleted(): void
    {
        $reader = $this->userWithPermissions(['roles.view']);
        Sanctum::actingAs($reader);
        $this->getJson('/api/v1/users')->assertForbidden();
        $this->postJson('/api/v1/roles', [])->assertForbidden();

        $manager = $this->userWithPermissions([
            'users.view', 'users.manage', 'roles.view', 'roles.manage',
        ]);
        $role = Role::query()->create(['name' => 'Clerk', 'slug' => 'clerk']);
        Sanctum::actingAs($manager);
        $this->postJson('/api/v1/users', [
            'name' => 'Clerk User',
            'email' => 'clerk@example.test',
            'password' => 'a valid initial password',
            'password_confirmation' => 'a valid initial password',
            'role_ids' => [$role->id],
        ])->assertCreated();

        $this->deleteJson("/api/v1/roles/{$role->id}")->assertStatus(409);
    }

    public function test_user_managers_cannot_assign_financial_roles_without_role_management_access(): void
    {
        $userManager = $this->userWithPermissions(['users.view', 'users.manage']);
        $financePermission = Permission::query()->create([
            'name' => 'View Finance',
            'slug' => 'finance.view',
            'module' => 'finance',
        ]);
        $financeRole = Role::query()->create([
            'name' => 'Finance Reader',
            'slug' => 'finance-reader',
        ]);
        $financeRole->permissions()->attach($financePermission);
        Sanctum::actingAs($userManager);

        $this->postJson('/api/v1/users', [
            'name' => 'New Accountant',
            'email' => 'new-accountant@example.test',
            'password' => 'a secure initial password',
            'password_confirmation' => 'a secure initial password',
            'role_ids' => [$financeRole->id],
        ])->assertForbidden();

        $this->assertDatabaseMissing('users', ['email' => 'new-accountant@example.test']);
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Access Manager',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create([
            'name' => 'Access Role '.uniqid(),
            'slug' => 'access-'.uniqid(),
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
