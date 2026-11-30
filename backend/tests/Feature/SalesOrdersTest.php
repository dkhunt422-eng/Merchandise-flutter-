<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\InventoryItem;
use App\Models\Permission;
use App\Models\Role;
use App\Models\SalesOrder;
use App\Models\StockTransaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SalesOrdersTest extends TestCase
{
    use RefreshDatabase;

    public function test_order_confirmation_does_not_move_stock_and_invoicing_does(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'sales_orders.view', 'sales_orders.create', 'sales_orders.update',
            'sales_orders.confirm', 'sales_orders.cancel', 'sales_orders.invoice', 'bills.create',
        ]));
        $customer = Customer::query()->create(['name' => 'Anita Jewellers']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-ORD-001', 'name' => 'Silver chain', 'unit' => 'piece',
            'quantity_on_hand' => '5.000', 'net_weight_on_hand_g' => '50.000',
            'reorder_level' => '0.000',
        ]);
        $payload = [
            'order_number' => 'RS-ORDER-9101',
            'customer_id' => $customer->id,
            'order_date' => '2026-11-27',
            'discount_amount' => '10.00',
            'tax_percent' => '5.000',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '2.000',
                'gross_weight_g' => '12.000',
                'net_weight_g' => '10.000',
                'unit_rate' => '100.00',
                'making_charge' => '5.00',
            ]],
        ];

        $created = $this->postJson('/api/v1/sales-orders', $payload)
            ->assertCreated()
            ->assertJsonPath('data.status', 'draft')
            ->assertJsonPath('data.subtotal', '1010.00')
            ->assertJsonPath('data.tax_amount', '50.00')
            ->assertJsonPath('data.total_amount', '1050.00');
        $orderId = $created->json('data.id');
        $this->assertSame('5.000', $item->fresh()->quantity_on_hand);
        $this->assertSame(0, StockTransaction::query()->count());

        $this->postJson("/api/v1/sales-orders/{$orderId}/confirm")
            ->assertOk()->assertJsonPath('data.status', 'confirmed');
        $this->assertSame('5.000', $item->fresh()->quantity_on_hand);
        $this->assertSame(0, StockTransaction::query()->count());

        $this->postJson("/api/v1/sales-orders/{$orderId}/invoice", [
            'bill_number' => 'RS-INV-9101',
            'billed_at' => '2026-11-27',
        ])->assertOk()
            ->assertJsonPath('data.status', 'invoiced')
            ->assertJsonPath('data.invoice.bill_number', 'RS-INV-9101');

        $this->assertSame('3.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('40.000', $item->fresh()->net_weight_on_hand_g);
        $this->assertDatabaseHas('stock_transactions', [
            'type' => 'sales_issue',
            'reference_code' => 'RS-INV-9101',
            'quantity_delta' => '-2.000',
            'net_weight_delta_g' => '-10.000',
        ]);
        $this->postJson("/api/v1/sales-orders/{$orderId}/invoice", [
            'bill_number' => 'RS-INV-9102',
            'billed_at' => '2026-11-28',
        ])->assertStatus(409);
    }

    public function test_stock_shortage_during_invoice_keeps_confirmed_order_and_rolls_back_bill(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'sales_orders.create', 'sales_orders.confirm', 'sales_orders.invoice', 'bills.create',
        ]));
        $customer = Customer::query()->create(['name' => 'Kalyan Silvers']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-ORD-002', 'name' => 'Silver ring', 'unit' => 'piece',
            'quantity_on_hand' => '1.000', 'net_weight_on_hand_g' => '10.000',
            'reorder_level' => '0.000',
        ]);
        $orderId = $this->postJson('/api/v1/sales-orders', [
            'order_number' => 'RS-ORDER-9102',
            'customer_id' => $customer->id,
            'order_date' => '2026-11-27',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '2.000',
                'net_weight_g' => '8.000',
                'unit_rate' => '100.00',
            ]],
        ])->assertCreated()->json('data.id');
        $this->postJson("/api/v1/sales-orders/{$orderId}/confirm")->assertOk();
        $this->postJson("/api/v1/sales-orders/{$orderId}/invoice", [
            'bill_number' => 'RS-INV-9103',
            'billed_at' => '2026-11-27',
        ])->assertUnprocessable();

        $this->assertSame('confirmed', SalesOrder::query()->findOrFail($orderId)->status);
        $this->assertSame('1.000', $item->fresh()->quantity_on_hand);
        $this->assertDatabaseCount('sales_bills', 0);
        $this->assertDatabaseCount('stock_transactions', 0);
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Sales User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Sales Role '.uniqid(), 'slug' => 'sales-'.uniqid()]);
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
