<?php

namespace Tests\Feature;

use App\Models\InventoryItem;
use App\Models\AppNotification;
use App\Models\Employee;
use App\Models\Expense;
use App\Models\LeaveRequest;
use App\Models\Permission;
use App\Models\PurchaseOrder;
use App\Models\Role;
use App\Models\SalesBill;
use App\Models\StockTransaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class InventoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_inventory_creation_and_adjustments_record_a_stock_ledger(): void
    {
        $user = $this->userWithPermissions([
            'inventory.view', 'inventory.create', 'inventory.adjust',
        ]);
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/inventory', [
            'sku' => 'RS-RAW-001',
            'name' => 'Raw silver grain',
            'material_type' => 'Silver',
            'purity_percent' => '99.900',
            'unit' => 'g',
            'reorder_level' => '2.000',
            'opening_quantity' => '5.000',
            'opening_net_weight_g' => '20.000',
        ])->assertCreated()
            ->assertJsonPath('data.quantity_on_hand', '5.000')
            ->assertJsonPath('data.net_weight_on_hand_g', '20.000');

        $item = InventoryItem::query()->where('sku', 'RS-RAW-001')->firstOrFail();
        $this->assertDatabaseHas('stock_transactions', [
            'inventory_item_id' => $item->id,
            'type' => 'opening',
            'quantity_delta' => '5.000',
        ]);

        $this->postJson("/api/v1/inventory/{$item->id}/adjustments", [
            'quantity_delta' => '-1.000',
            'net_weight_delta_g' => '-2.500',
            'notes' => 'Production issue',
        ])->assertOk()
            ->assertJsonPath('data.quantity_on_hand', '4.000')
            ->assertJsonPath('data.net_weight_on_hand_g', '17.500');

        $this->getJson("/api/v1/inventory/{$item->id}/transactions")
            ->assertOk()
            ->assertJsonCount(2, 'data');
    }

    public function test_low_stock_alert_is_sent_on_threshold_crossing_and_not_repeated_until_restocked(): void
    {
        $user = $this->userWithPermissions([
            'inventory.view', 'inventory.create', 'inventory.adjust', 'notifications.view',
        ]);
        Sanctum::actingAs($user);

        $itemId = $this->postJson('/api/v1/inventory', [
            'sku' => 'RS-LOW-001',
            'name' => 'Silver wire',
            'unit' => 'g',
            'reorder_level' => '2.000',
            'opening_quantity' => '3.000',
            'opening_net_weight_g' => '3.000',
        ])->assertCreated()->json('data.id');
        $this->assertDatabaseCount('notifications', 0);

        $adjust = fn (string $delta) => $this->postJson("/api/v1/inventory/{$itemId}/adjustments", [
            'quantity_delta' => $delta,
            'net_weight_delta_g' => $delta,
            'notes' => 'Threshold crossing test',
        ])->assertOk();

        $adjust('-1.001');
        $this->assertDatabaseCount('notifications', 1);
        $this->assertDatabaseHas('notifications', [
            'user_id' => $user->id,
            'type' => 'inventory',
            'title' => 'Low stock: Silver wire',
        ]);

        $adjust('-0.500');
        $this->assertDatabaseCount('notifications', 1);
        $adjust('1.000');
        $adjust('-0.600');
        $this->assertDatabaseCount('notifications', 2);
    }

    public function test_stock_cannot_be_adjusted_below_zero_and_permissions_are_enforced(): void
    {
        $user = $this->userWithPermissions(['inventory.view', 'inventory.create', 'inventory.adjust']);
        Sanctum::actingAs($user);

        $item = InventoryItem::query()->create([
            'sku' => 'RS-RAW-002',
            'name' => 'Silver wire',
            'unit' => 'g',
            'quantity_on_hand' => '1.000',
            'net_weight_on_hand_g' => '1.000',
            'reorder_level' => '0.000',
        ]);

        $this->postJson("/api/v1/inventory/{$item->id}/adjustments", [
            'quantity_delta' => '-2.000',
            'net_weight_delta_g' => '0.000',
            'notes' => 'Invalid issue',
        ])->assertUnprocessable();

        $this->assertSame('1.000', $item->fresh()->quantity_on_hand);
        $this->assertDatabaseCount('stock_transactions', 0);

        $withoutPermission = User::query()->create([
            'name' => 'Read Only',
            'email' => 'reader@example.test',
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        Sanctum::actingAs($withoutPermission);
        $this->getJson('/api/v1/inventory')->assertForbidden();
    }

    public function test_inventory_policy_separates_item_view_and_update_access(): void
    {
        $reader = $this->userWithPermissions(['inventory.view']);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-POLICY-001',
            'name' => 'Policy test silver',
            'unit' => 'g',
            'quantity_on_hand' => '0.000',
            'net_weight_on_hand_g' => '0.000',
            'reorder_level' => '0.000',
        ]);
        Sanctum::actingAs($reader);

        $this->getJson("/api/v1/inventory/{$item->id}")->assertOk();
        $this->putJson("/api/v1/inventory/{$item->id}", [
            'name' => 'Changed without update permission',
        ])->assertForbidden();

        $this->assertSame('Policy test silver', $item->fresh()->name);
    }

    public function test_dashboard_summary_uses_database_inventory_values(): void
    {
        $user = $this->userWithPermissions(['dashboard.view']);
        Sanctum::actingAs($user);
        InventoryItem::query()->create([
            'sku' => 'RS-DASH-001',
            'name' => 'Finished anklet',
            'unit' => 'piece',
            'quantity_on_hand' => '2.000',
            'net_weight_on_hand_g' => '44.500',
            'reorder_level' => '2.000',
        ]);

        $this->getJson('/api/v1/dashboard')->assertOk()
            ->assertJsonPath('data.inventory.items', 1)
            ->assertJsonPath('data.inventory.low_stock_items', 1)
            ->assertJsonMissingPath('data.silver_rate');
    }

    public function test_dashboard_adds_permission_scoped_business_summaries(): void
    {
        $user = $this->userWithPermissions([
            'dashboard.view', 'inventory.view', 'employees.view', 'leaves.approve',
            'finance.view', 'notifications.view',
        ]);
        Sanctum::actingAs($user);

        $item = InventoryItem::query()->create([
            'sku' => 'RS-DASH-RECENT',
            'name' => 'Silver wire',
            'unit' => 'g',
            'quantity_on_hand' => '4.000',
            'net_weight_on_hand_g' => '12.500',
            'reorder_level' => '0.000',
        ]);
        StockTransaction::query()->create([
            'inventory_item_id' => $item->id,
            'user_id' => $user->id,
            'type' => 'opening',
            'quantity_delta' => '4.000',
            'net_weight_delta_g' => '12.500',
        ]);
        $employee = Employee::query()->create([
            'employee_code' => 'RS-DASH-EMP',
            'name' => 'Asha Rao',
            'employment_status' => 'active',
        ]);
        LeaveRequest::query()->create([
            'employee_id' => $employee->id,
            'leave_type' => 'sick',
            'start_date' => now()->toDateString(),
            'end_date' => now()->toDateString(),
            'reason' => 'Medical appointment',
            'status' => 'pending',
        ]);
        AppNotification::query()->create([
            'user_id' => $user->id,
            'title' => 'Low stock review',
            'message' => 'Review reorder levels.',
            'type' => 'inventory',
        ]);

        $this->getJson('/api/v1/dashboard')->assertOk()
            ->assertJsonPath('data.workforce.active_employees', 1)
            ->assertJsonPath('data.leaves.pending_requests', 1)
            ->assertJsonPath('data.finance.receivables', '0.00')
            ->assertJsonPath('data.finance.payables', '0.00')
            ->assertJsonPath('data.notifications.unread_count', 1)
            ->assertJsonPath('data.recent_transactions.0.item_name', 'Silver wire')
            ->assertJsonMissingPath('data.silver_rate');
    }

    public function test_dashboard_recent_transactions_include_permitted_business_activity(): void
    {
        $user = $this->userWithPermissions([
            'dashboard.view', 'inventory.view', 'bills.view', 'purchases.view', 'expenses.view',
        ]);
        Sanctum::actingAs($user);

        $item = InventoryItem::query()->create([
            'sku' => 'RS-DASH-ACTIVITY',
            'name' => 'Silver sheet',
            'unit' => 'g',
            'quantity_on_hand' => '2.000',
            'net_weight_on_hand_g' => '18.250',
            'reorder_level' => '0.000',
        ]);
        StockTransaction::query()->create([
            'inventory_item_id' => $item->id,
            'user_id' => $user->id,
            'type' => 'opening',
            'quantity_delta' => '2.000',
            'net_weight_delta_g' => '18.250',
        ]);
        SalesBill::factory()->create([
            'bill_number' => 'RS-DASH-INV',
            'total_amount' => '350.00',
        ]);
        PurchaseOrder::factory()->create([
            'purchase_number' => 'RS-DASH-PO',
            'order_status' => 'received',
            'status' => 'unpaid',
            'total_amount' => '250.00',
        ]);
        Expense::factory()->create([
            'category' => 'utilities',
            'description' => 'Workshop electricity',
            'amount' => '125.00',
        ]);

        $this->getJson('/api/v1/dashboard')->assertOk()
            ->assertJsonCount(4, 'data.recent_transactions')
            ->assertJsonFragment([
                'source_type' => 'stock_movement',
                'title' => 'Silver sheet',
                'net_weight_delta_g' => '18.250',
            ])
            ->assertJsonFragment([
                'source_type' => 'sales_invoice',
                'title' => 'Invoice RS-DASH-INV',
                'amount' => '350.00',
            ])
            ->assertJsonFragment([
                'source_type' => 'purchase_receipt',
                'title' => 'Purchase received RS-DASH-PO',
                'amount' => '250.00',
            ])
            ->assertJsonFragment([
                'source_type' => 'expense',
                'title' => 'Workshop electricity',
                'amount' => '125.00',
            ]);
    }

    public function test_dashboard_does_not_include_financial_or_notification_data_without_permission(): void
    {
        Expense::factory()->create([
            'description' => 'Private expense',
            'amount' => '99.00',
        ]);
        Sanctum::actingAs($this->userWithPermissions(['dashboard.view']));

        $this->getJson('/api/v1/dashboard')->assertOk()
            ->assertJsonMissingPath('data.finance')
            ->assertJsonMissingPath('data.notifications')
            ->assertJsonMissingPath('data.recent_transactions')
            ->assertJsonMissingPath('data.workforce')
            ->assertJsonMissingPath('data.leaves');
    }

    public function test_category_permissions_and_archive_rules_are_enforced(): void
    {
        $user = $this->userWithPermissions(['inventory.view', 'inventory.categories.manage']);
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/v1/inventory/categories', ['name' => 'Raw Silver'])
            ->assertCreated()
            ->assertJsonPath('data.slug', 'raw-silver');

        $categoryId = $response->json('data.id');
        $this->putJson("/api/v1/inventory/categories/{$categoryId}", ['name' => 'Sheet silver'])
            ->assertOk()
            ->assertJsonPath('data.slug', 'sheet-silver');

        $otherCategory = $this->postJson('/api/v1/inventory/categories', ['name' => 'Consumables'])
            ->assertCreated();
        $otherCategoryId = $otherCategory->json('data.id');
        $this->putJson("/api/v1/inventory/categories/{$otherCategoryId}", ['name' => 'Sheet silver'])
            ->assertUnprocessable();

        InventoryItem::query()->create([
            'category_id' => $categoryId,
            'sku' => 'RS-CAT-001',
            'name' => 'Silver sheet',
            'unit' => 'g',
        ]);

        $this->deleteJson("/api/v1/inventory/categories/{$categoryId}")
            ->assertStatus(409);

        $this->deleteJson("/api/v1/inventory/categories/{$otherCategoryId}")
            ->assertOk();
    }

    public function test_rate_fields_are_hidden_and_write_protected_without_finance_permission(): void
    {
        $user = $this->userWithPermissions(['inventory.view', 'inventory.create']);
        Sanctum::actingAs($user);
        $item = InventoryItem::query()->create([
            'sku' => 'RS-RATE-001',
            'name' => 'Silver ring',
            'unit' => 'piece',
            'purchase_rate' => '100.00',
            'sale_rate' => '120.00',
        ]);

        $this->getJson("/api/v1/inventory/{$item->id}")
            ->assertOk()
            ->assertJsonMissingPath('data.purchase_rate')
            ->assertJsonMissingPath('data.sale_rate');

        $this->postJson('/api/v1/inventory', [
            'sku' => 'RS-RATE-002',
            'name' => 'Silver chain',
            'unit' => 'piece',
            'sale_rate' => '120.00',
        ])->assertForbidden();
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Stock Manager',
            'email' => 'stock@example.test',
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Inventory', 'slug' => 'inventory']);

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
