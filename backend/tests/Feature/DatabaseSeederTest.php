<?php

namespace Tests\Feature;

use App\Models\Role;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DatabaseSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_operational_roles_can_view_notifications_for_their_workflows(): void
    {
        $this->seed(DatabaseSeeder::class);

        foreach (['inventory-manager', 'production-manager'] as $slug) {
            $role = Role::query()->where('slug', $slug)->firstOrFail();
            $this->assertTrue(
                $role->permissions()->where('slug', 'notifications.view')->exists(),
                "The {$slug} role must be able to view its workflow alerts.",
            );
        }
    }

    public function test_inventory_managers_can_receive_purchase_orders_but_accountants_cannot(): void
    {
        $this->seed(DatabaseSeeder::class);

        $inventoryManager = Role::query()->where('slug', 'inventory-manager')->firstOrFail();
        $accountant = Role::query()->where('slug', 'accountant')->firstOrFail();

        $this->assertTrue($inventoryManager->permissions()->where('slug', 'purchases.receive')->exists());
        $this->assertFalse($accountant->permissions()->where('slug', 'purchases.receive')->exists());
    }
}
