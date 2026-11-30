<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\InventoryItem;
use App\Models\Permission;
use App\Models\Role;
use App\Models\SalesBill;
use App\Models\StockTransaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SalesBillingTest extends TestCase
{
    use RefreshDatabase;

    public function test_bill_pricing_stock_issue_and_partial_payments_use_decimal_ledger(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'bills.view', 'bills.create', 'bills.update', 'bills.pay',
        ]));
        $customer = Customer::query()->create(['name' => 'Anita Jewellers']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-SALE-001',
            'name' => 'Silver chain',
            'unit' => 'piece',
            'quantity_on_hand' => '5.000',
            'net_weight_on_hand_g' => '50.000',
            'reorder_level' => '0.000',
        ]);

        $response = $this->postJson('/api/v1/bills', [
            'bill_number' => 'RS-INV-9001',
            'customer_id' => $customer->id,
            'billed_at' => '2026-11-27',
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
        ])->assertCreated()
            ->assertJsonPath('data.subtotal', '1010.00')
            ->assertJsonPath('data.tax_amount', '50.00')
            ->assertJsonPath('data.total_amount', '1050.00')
            ->assertJsonPath('data.balance_due', '1050.00');
        $billId = $response->json('data.id');

        $this->assertSame('3.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('40.000', $item->fresh()->net_weight_on_hand_g);
        $this->assertDatabaseHas('stock_transactions', [
            'type' => 'sales_issue',
            'reference_code' => 'RS-INV-9001',
            'quantity_delta' => '-2.000',
            'net_weight_delta_g' => '-10.000',
        ]);

        $this->postJson("/api/v1/bills/{$billId}/payments", [
            'amount' => '300.00',
            'payment_method' => 'upi',
            'reference' => 'UPI-9001',
        ])->assertOk()
            ->assertJsonPath('data.status', 'partial')
            ->assertJsonPath('data.paid_amount', '300.00')
            ->assertJsonPath('data.balance_due', '750.00');

        $this->postJson("/api/v1/bills/{$billId}/payments", [
            'amount' => '750.00',
            'payment_method' => 'bank',
        ])->assertOk()
            ->assertJsonPath('data.status', 'paid')
            ->assertJsonPath('data.balance_due', '0.00')
            ->assertJsonCount(2, 'data.payments');

        $this->postJson("/api/v1/bills/{$billId}/payments", [
            'amount' => '0.01',
            'payment_method' => 'cash',
        ])->assertUnprocessable();
        $this->assertSame('1050.00', SalesBill::query()->findOrFail($billId)->paid_amount);
    }

    public function test_stock_shortage_and_over_discount_roll_back_bill_and_inventory(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'bills.view', 'bills.create', 'bills.update',
        ]));
        $customer = Customer::query()->create(['name' => 'Kalyan Silvers']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-SALE-002',
            'name' => 'Silver ring',
            'unit' => 'piece',
            'quantity_on_hand' => '1.000',
            'net_weight_on_hand_g' => '8.000',
            'reorder_level' => '0.000',
        ]);

        $payload = [
            'bill_number' => 'RS-INV-9002',
            'customer_id' => $customer->id,
            'billed_at' => '2026-11-27',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '2.000',
                'net_weight_g' => '8.000',
                'unit_rate' => '100.00',
            ]],
        ];
        $this->postJson('/api/v1/bills', $payload)->assertUnprocessable();
        $this->assertSame('1.000', $item->fresh()->quantity_on_hand);
        $this->assertDatabaseCount('sales_bills', 0);
        $this->assertDatabaseCount('stock_transactions', 0);

        $payload['items'][0]['quantity'] = '1.000';
        $payload['discount_amount'] = '1000.00';
        $this->postJson('/api/v1/bills', $payload)->assertUnprocessable();
        $this->assertSame('1.000', $item->fresh()->quantity_on_hand);
        $this->assertDatabaseCount('sales_bills', 0);
        $this->assertDatabaseCount('stock_transactions', 0);
    }

    public function test_voiding_unpaid_bill_returns_stock_and_retains_audit_record(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'bills.view', 'bills.create', 'bills.update',
        ]));
        $customer = Customer::query()->create(['name' => 'Ramesh and Sons']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-SALE-003',
            'name' => 'Silver anklet',
            'unit' => 'piece',
            'quantity_on_hand' => '2.000',
            'net_weight_on_hand_g' => '30.000',
            'reorder_level' => '0.000',
        ]);
        $billId = $this->postJson('/api/v1/bills', [
            'bill_number' => 'RS-INV-9003',
            'customer_id' => $customer->id,
            'billed_at' => '2026-11-27',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '1.000',
                'net_weight_g' => '15.000',
                'unit_rate' => '80.00',
            ]],
        ])->assertCreated()->json('data.id');

        $this->deleteJson("/api/v1/bills/{$billId}")
            ->assertOk()->assertJsonPath('data.status', 'void');
        $this->assertSame('2.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('30.000', $item->fresh()->net_weight_on_hand_g);
        $this->assertSame('void', SalesBill::query()->findOrFail($billId)->status);
        $this->assertSame(2, StockTransaction::query()->count());
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Accountant',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Billing Role '.uniqid(), 'slug' => 'billing-'.uniqid()]);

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
