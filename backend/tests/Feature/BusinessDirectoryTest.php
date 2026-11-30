<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\Permission;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BusinessDirectoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_customers_can_be_searched_created_updated_and_archived(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'customers.view', 'customers.create', 'customers.update', 'customers.delete',
        ]));

        $created = $this->postJson('/api/v1/customers', [
            'name' => 'Rajesh Jewellers',
            'customer_type' => 'wholesale',
            'phone' => '+91 98765 43210',
            'city' => 'Surat',
        ])->assertCreated()
            ->assertJsonPath('data.customer_type', 'wholesale');

        $id = $created->json('data.id');
        $this->getJson('/api/v1/customers?q=Rajesh&customer_type=wholesale')
            ->assertOk()
            ->assertJsonPath('data.0.id', $id);

        $this->putJson("/api/v1/customers/{$id}", [
            'name' => 'Rajesh Jewellers',
            'customer_type' => 'retail',
            'phone' => '+91 98765 43210',
            'city' => 'Mumbai',
        ])->assertOk()->assertJsonPath('data.city', 'Mumbai');

        $this->deleteJson("/api/v1/customers/{$id}")->assertOk();
        $this->assertSoftDeleted('customers', ['id' => $id]);
        $this->getJson('/api/v1/customers')->assertJsonCount(0, 'data');
    }

    public function test_supplier_directory_is_permission_protected_and_validated(): void
    {
        $user = $this->userWithPermissions(['suppliers.view', 'suppliers.create']);
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/suppliers', [
            'name' => 'Silver Metals Co.',
            'email' => 'not-an-email',
        ])->assertUnprocessable()->assertJsonValidationErrors('email');

        $created = $this->postJson('/api/v1/suppliers', [
            'name' => 'Silver Metals Co.',
            'phone' => '02200001111',
            'tax_id' => 'GST-EXAMPLE',
        ])->assertCreated()->assertJsonPath('data.name', 'Silver Metals Co.');

        $supplier = Supplier::query()->findOrFail($created->json('data.id'));
        $this->assertSame('GST-EXAMPLE', $supplier->tax_id);

        $readOnly = $this->userWithPermissions(['suppliers.view']);
        Sanctum::actingAs($readOnly);
        $this->postJson('/api/v1/suppliers', ['name' => 'Blocked Supplier'])->assertForbidden();
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Directory Manager',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create([
            'name' => 'Directory Role '.uniqid(),
            'slug' => 'directory-'.uniqid(),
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
