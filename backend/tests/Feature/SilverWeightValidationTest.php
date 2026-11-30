<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\InventoryItem;
use App\Models\Permission;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SilverWeightValidationTest extends TestCase
{
    use RefreshDatabase;

    public function test_purchase_order_invoice_and_sales_order_reject_net_weight_above_gross(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'purchases.create', 'purchases.receive', 'bills.create', 'sales_orders.create',
        ]));

        $customer = Customer::query()->create(['name' => 'Weight Validation Customer']);
        $supplier = Supplier::query()->create(['name' => 'Weight Validation Supplier']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-WEIGHT-001',
            'name' => 'Silver item',
            'unit' => 'piece',
            'quantity_on_hand' => '10.000',
            'net_weight_on_hand_g' => '100.000',
            'reorder_level' => '0.000',
        ]);
        $line = [
            'inventory_item_id' => $item->id,
            'quantity' => '1.000',
            'gross_weight_g' => '9.000',
            'net_weight_g' => '9.001',
            'unit_rate' => '100.00',
        ];

        $this->postJson('/api/v1/bills', [
            'bill_number' => 'RS-WEIGHT-BILL-001',
            'customer_id' => $customer->id,
            'billed_at' => '2026-11-27',
            'items' => [$line],
        ])->assertUnprocessable()->assertJsonValidationErrors('items.0.net_weight_g');

        $this->postJson('/api/v1/sales-orders', [
            'order_number' => 'RS-WEIGHT-ORDER-001',
            'customer_id' => $customer->id,
            'order_date' => '2026-11-27',
            'items' => [$line],
        ])->assertUnprocessable()->assertJsonValidationErrors('items.0.net_weight_g');

        $this->postJson('/api/v1/purchases', [
            'purchase_number' => 'RS-WEIGHT-PURCHASE-001',
            'supplier_id' => $supplier->id,
            'purchased_at' => '2026-11-27',
            'items' => [$line],
        ])->assertUnprocessable()->assertJsonValidationErrors('items.0.net_weight_g');

        $this->assertDatabaseCount('sales_bills', 0);
        $this->assertDatabaseCount('sales_orders', 0);
        $this->assertDatabaseCount('purchase_orders', 0);
        $this->assertDatabaseCount('stock_transactions', 0);
        $this->assertSame('10.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('100.000', $item->fresh()->net_weight_on_hand_g);

        unset($line['gross_weight_g']);
        $purchase = $this->postJson('/api/v1/purchases', [
            'purchase_number' => 'RS-WEIGHT-PURCHASE-002',
            'supplier_id' => $supplier->id,
            'purchased_at' => '2026-11-27',
            'items' => [$line],
        ])->assertCreated()
            ->assertJsonPath('data.items.0.gross_weight_g', null);

        $this->assertDatabaseHas('purchase_order_items', [
            'id' => $purchase->json('data.items.0.id'),
            'gross_weight_g' => null,
        ]);
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Silver Weight Validator',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create([
            'name' => 'Weight Validation Role '.uniqid(),
            'slug' => 'weight-validation-'.uniqid(),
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
