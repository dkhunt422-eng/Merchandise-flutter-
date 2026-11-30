<?php

namespace Tests\Feature;

use App\Models\InventoryItem;
use App\Models\Permission;
use App\Models\Role;
use App\Models\Supplier;
use App\Models\User;
use App\Services\InventoryService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PurchasingTest extends TestCase
{
    use RefreshDatabase;

    public function test_purchase_receipt_increases_stock_and_tracks_supplier_payments(): void
    {
        $actor = $this->userWithPermissions([
            'purchases.view', 'purchases.create', 'purchases.update', 'purchases.receive', 'purchases.pay',
        ]);
        Sanctum::actingAs($actor);
        $supplier = Supplier::query()->create(['name' => 'Surat Silver Supply']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-PUR-001',
            'name' => 'Silver wire',
            'unit' => 'g',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);

        $response = $this->postJson('/api/v1/purchases', [
            'purchase_number' => 'RS-PO-9001',
            'supplier_id' => $supplier->id,
            'purchased_at' => '2026-11-27',
            'discount_amount' => '0.00',
            'tax_percent' => '5.000',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '2.000',
                'gross_weight_g' => '13.000',
                'net_weight_g' => '12.000',
                'unit_rate' => '90.00',
                'making_charge' => '5.00',
            ]],
        ])->assertCreated()
            ->assertJsonPath('data.subtotal', '1090.00')
            ->assertJsonPath('data.tax_amount', '54.50')
            ->assertJsonPath('data.total_amount', '1144.50')
            ->assertJsonPath('data.balance_due', '1144.50');
        $purchaseId = $response->json('data.id');

        $this->assertSame('2.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('12.000', $item->fresh()->net_weight_on_hand_g);
        $this->assertDatabaseHas('stock_transactions', [
            'type' => 'purchase_receipt',
            'reference_code' => 'RS-PO-9001',
            'quantity_delta' => '2.000',
            'net_weight_delta_g' => '12.000',
        ]);

        $this->postJson("/api/v1/purchases/{$purchaseId}/payments", [
            'amount' => '500.00',
            'payment_method' => 'bank',
            'reference' => 'TRF-9001',
        ])->assertOk()
            ->assertJsonPath('data.status', 'partial')
            ->assertJsonPath('data.paid_amount', '500.00')
            ->assertJsonPath('data.balance_due', '644.50');

        $this->postJson("/api/v1/purchases/{$purchaseId}/payments", [
            'amount' => '700.00',
            'payment_method' => 'upi',
        ])->assertUnprocessable();
    }

    public function test_voiding_received_purchase_returns_stock_and_refuses_if_stock_was_consumed(): void
    {
        $actor = $this->userWithPermissions([
            'purchases.view', 'purchases.create', 'purchases.update', 'purchases.receive',
        ]);
        Sanctum::actingAs($actor);
        $supplier = Supplier::query()->create(['name' => 'Rajkot Silver Traders']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-PUR-002',
            'name' => 'Silver grain',
            'unit' => 'g',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);
        $purchaseId = $this->postJson('/api/v1/purchases', [
            'purchase_number' => 'RS-PO-9002',
            'supplier_id' => $supplier->id,
            'purchased_at' => '2026-11-27',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '1.000',
                'net_weight_g' => '10.000',
                'unit_rate' => '80.00',
            ]],
        ])->assertCreated()->json('data.id');

        app(InventoryService::class)->adjust($item, $actor, [
            'quantity_delta' => '-1.000',
            'net_weight_delta_g' => '-10.000',
            'notes' => 'Consumed in a test workflow',
        ], 'production_issue');
        $this->deleteJson("/api/v1/purchases/{$purchaseId}")->assertUnprocessable();
        $this->assertSame('received', \App\Models\PurchaseOrder::query()->findOrFail($purchaseId)->status);
        $this->assertDatabaseMissing('stock_transactions', ['type' => 'purchase_return']);

        app(InventoryService::class)->adjust($item->fresh(), $actor, [
            'quantity_delta' => '1.000',
            'net_weight_delta_g' => '10.000',
            'notes' => 'Return test stock',
        ], 'adjustment');
        $this->deleteJson("/api/v1/purchases/{$purchaseId}")
            ->assertOk()->assertJsonPath('data.status', 'void');
        $this->assertSame('0.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('0.000', $item->fresh()->net_weight_on_hand_g);
    }

    public function test_purchase_order_stock_moves_only_when_the_order_is_received(): void
    {
        $actor = $this->userWithPermissions([
            'purchases.view', 'purchases.create', 'purchases.update', 'purchases.receive', 'purchases.pay',
            'finance.view', 'suppliers.view', 'reports.view',
        ]);
        Sanctum::actingAs($actor);
        $supplier = Supplier::query()->create(['name' => 'Ahmedabad Silver House']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-PO-DRAFT-001',
            'name' => 'Silver chain stock',
            'unit' => 'g',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);

        $purchaseId = $this->postJson('/api/v1/purchases', [
            'purchase_number' => 'RS-PO-DRAFT-001',
            'supplier_id' => $supplier->id,
            'purchased_at' => now()->toDateString(),
            'order_status' => 'draft',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '2.000',
                'gross_weight_g' => '12.000',
                'net_weight_g' => '10.000',
                'unit_rate' => '100.00',
            ]],
        ])->assertCreated()
            ->assertJsonPath('data.order_status', 'draft')
            ->assertJsonPath('data.payment_status', 'not_due')
            ->assertJsonPath('data.balance_due', '0.00')
            ->json('data.id');

        $this->assertSame('0.000', $item->fresh()->quantity_on_hand);
        $this->assertDatabaseMissing('stock_transactions', [
            'reference_code' => 'RS-PO-DRAFT-001',
            'type' => 'purchase_receipt',
        ]);
        $this->getJson('/api/v1/purchases?order_status=draft')
            ->assertOk()->assertJsonPath('data.0.order_status', 'draft');
        $this->getJson('/api/v1/purchases?status=received')
            ->assertOk()->assertJsonCount(0, 'data');
        $this->getJson('/api/v1/finance/summary')
            ->assertOk()
            ->assertJsonPath('data.payables', '0.00')
            ->assertJsonPath('data.purchases_this_month', '0.00');
        $this->getJson("/api/v1/suppliers/{$supplier->id}/account")
            ->assertOk()
            ->assertJsonPath('data.purchase_count', 0)
            ->assertJsonPath('data.outstanding_balance', '0.00');
        $period = 'from='.now()->toDateString().'&to='.now()->toDateString();
        $this->getJson("/api/v1/reports/purchases?{$period}")
            ->assertOk()
            ->assertJsonPath('data.summary.purchases', 0)
            ->assertJsonPath('data.summary.total_amount', '0.00');
        $this->postJson("/api/v1/purchases/{$purchaseId}/payments", [
            'amount' => '10.00',
            'payment_method' => 'bank',
        ])->assertConflict();

        $this->postJson("/api/v1/purchases/{$purchaseId}/order")
            ->assertOk()->assertJsonPath('data.order_status', 'ordered');
        $this->postJson("/api/v1/purchases/{$purchaseId}/receive")
            ->assertOk()
            ->assertJsonPath('data.order_status', 'received')
            ->assertJsonPath('data.payment_status', 'unpaid')
            ->assertJsonPath('data.balance_due', '1000.00');
        $this->assertSame('2.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('10.000', $item->fresh()->net_weight_on_hand_g);
        $this->assertDatabaseHas('stock_transactions', [
            'reference_code' => 'RS-PO-DRAFT-001',
            'type' => 'purchase_receipt',
            'quantity_delta' => '2.000',
            'net_weight_delta_g' => '10.000',
        ]);
        $this->getJson('/api/v1/finance/summary')
            ->assertOk()
            ->assertJsonPath('data.payables', '1000.00')
            ->assertJsonPath('data.purchases_this_month', '1000.00');
        $this->getJson("/api/v1/suppliers/{$supplier->id}/account")
            ->assertOk()
            ->assertJsonPath('data.purchase_count', 1)
            ->assertJsonPath('data.outstanding_balance', '1000.00');
        $this->getJson("/api/v1/reports/purchases?{$period}")
            ->assertOk()
            ->assertJsonPath('data.summary.purchases', 1)
            ->assertJsonPath('data.summary.total_amount', '1000.00');
        $this->postJson("/api/v1/purchases/{$purchaseId}/receive")->assertConflict();

        $this->postJson("/api/v1/purchases/{$purchaseId}/payments", [
            'amount' => '400.00',
            'payment_method' => 'bank',
        ])->assertOk()->assertJsonPath('data.balance_due', '600.00');
        $this->getJson('/api/v1/finance/summary')
            ->assertOk()->assertJsonPath('data.payables', '600.00');
        $this->getJson("/api/v1/suppliers/{$supplier->id}/account")
            ->assertOk()->assertJsonPath('data.outstanding_balance', '600.00');
        $this->deleteJson("/api/v1/purchases/{$purchaseId}")->assertConflict();
    }

    public function test_receiving_purchase_orders_requires_its_permission(): void
    {
        $actor = $this->userWithPermissions(['purchases.create', 'purchases.update']);
        Sanctum::actingAs($actor);
        $supplier = Supplier::query()->create(['name' => 'Vadodara Metals']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-PO-PERM-001',
            'name' => 'Silver sheet',
            'unit' => 'g',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);
        $payload = [
            'supplier_id' => $supplier->id,
            'purchased_at' => '2026-11-28',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '1.000',
                'net_weight_g' => '1.000',
                'unit_rate' => '100.00',
            ]],
        ];

        $this->postJson('/api/v1/purchases', [
            ...$payload,
            'purchase_number' => 'RS-PO-PERM-RECEIVED',
        ])->assertForbidden();

        $purchaseId = $this->postJson('/api/v1/purchases', [
            ...$payload,
            'purchase_number' => 'RS-PO-PERM-DRAFT',
            'order_status' => 'draft',
        ])->assertCreated()->json('data.id');
        $this->postJson("/api/v1/purchases/{$purchaseId}/order")->assertOk();
        $this->postJson("/api/v1/purchases/{$purchaseId}/receive")->assertForbidden();
        $this->assertSame('0.000', $item->fresh()->quantity_on_hand);
    }

    public function test_draft_orders_can_be_edited_and_cancelled_without_stock_movements(): void
    {
        $actor = $this->userWithPermissions(['purchases.create', 'purchases.update']);
        Sanctum::actingAs($actor);
        $supplier = Supplier::query()->create(['name' => 'Rajkot Order Supplier']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-PO-CANCEL-001',
            'name' => 'Silver casting grain',
            'unit' => 'g',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);
        $purchaseId = $this->postJson('/api/v1/purchases', [
            'purchase_number' => 'RS-PO-CANCEL-001',
            'supplier_id' => $supplier->id,
            'purchased_at' => now()->toDateString(),
            'order_status' => 'draft',
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '1.000',
                'net_weight_g' => '5.000',
                'unit_rate' => '90.00',
            ]],
        ])->assertCreated()->json('data.id');

        $this->putJson("/api/v1/purchases/{$purchaseId}", [
            'purchase_number' => 'RS-PO-CANCEL-001',
            'supplier_id' => $supplier->id,
            'purchased_at' => now()->toDateString(),
            'items' => [[
                'inventory_item_id' => $item->id,
                'quantity' => '2.000',
                'net_weight_g' => '8.000',
                'unit_rate' => '95.00',
            ]],
        ])->assertOk()->assertJsonPath('data.order_status', 'draft');
        $this->postJson("/api/v1/purchases/{$purchaseId}/order")
            ->assertOk()->assertJsonPath('data.order_status', 'ordered');
        $this->deleteJson("/api/v1/purchases/{$purchaseId}")
            ->assertOk()
            ->assertJsonPath('data.order_status', 'cancelled')
            ->assertJsonPath('data.status', 'void')
            ->assertJsonPath('data.balance_due', '0.00');

        $this->assertSame('0.000', $item->fresh()->quantity_on_hand);
        $this->assertSame('0.000', $item->fresh()->net_weight_on_hand_g);
        $this->assertDatabaseMissing('stock_transactions', [
            'reference_code' => 'RS-PO-CANCEL-001',
        ]);
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Inventory Accountant',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Purchase Role '.uniqid(), 'slug' => 'purchase-'.uniqid()]);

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
