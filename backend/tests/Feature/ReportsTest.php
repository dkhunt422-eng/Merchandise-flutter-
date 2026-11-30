<?php

namespace Tests\Feature;

use App\Models\AttendanceRecord;
use App\Models\Customer;
use App\Models\CustomerPayment;
use App\Models\Employee;
use App\Models\Expense;
use App\Models\InventoryItem;
use App\Models\Permission;
use App\Models\ProductionJob;
use App\Models\PurchaseOrder;
use App\Models\Role;
use App\Models\SalesBill;
use App\Models\StockTransaction;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportsTest extends TestCase
{
    use RefreshDatabase;

    public function test_sales_report_filters_by_date_and_returns_database_totals(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['reports.view', 'bills.view']));
        $customer = Customer::query()->create(['name' => 'Anita Jewellers']);
        SalesBill::query()->create([
            'bill_number' => 'RS-REPORT-01',
            'customer_id' => $customer->id,
            'billed_at' => '2026-11-14',
            'subtotal' => '500.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '500.00',
            'paid_amount' => '125.00',
            'status' => 'partial',
        ]);
        SalesBill::query()->create([
            'bill_number' => 'RS-REPORT-02',
            'customer_id' => $customer->id,
            'billed_at' => '2026-10-31',
            'subtotal' => '900.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '900.00',
            'paid_amount' => '900.00',
            'status' => 'paid',
        ]);

        $this->getJson('/api/v1/reports/sales?from=2026-11-01&to=2026-11-30')
            ->assertOk()
            ->assertJsonPath('data.report', 'sales')
            ->assertJsonPath('data.summary.bills', 1)
            ->assertJsonPath('data.summary.total_amount', '500.00')
            ->assertJsonPath('data.summary.paid_amount', '125.00')
            ->assertJsonPath('data.rows.0.bill_number', 'RS-REPORT-01');

        Sanctum::actingAs($this->userWithPermissions(['reports.view']));
        $this->getJson('/api/v1/reports/sales?from=2026-11-01&to=2026-11-30')
            ->assertForbidden();
    }

    public function test_report_date_range_is_required_and_ordered(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['reports.view', 'inventory.view']));
        $this->getJson('/api/v1/reports/inventory?from=2026-11-30&to=2026-11-01')
            ->assertUnprocessable();
        $this->getJson('/api/v1/reports/inventory?to=2026-11-30')
            ->assertUnprocessable();
    }

    public function test_financial_report_reconciles_sales_purchases_payments_and_expenses(): void
    {
        $user = $this->userWithPermissions(['reports.view', 'finance.view']);
        $today = now()->toDateString();
        $customer = Customer::query()->create(['name' => 'Financial Report Customer']);
        $bill = SalesBill::query()->create([
            'bill_number' => 'RS-FIN-REPORT-01',
            'customer_id' => $customer->id,
            'billed_at' => $today,
            'subtotal' => '120.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '120.00',
            'paid_amount' => '30.00',
            'status' => 'partial',
        ]);
        CustomerPayment::query()->create([
            'sales_bill_id' => $bill->id,
            'amount' => '30.00',
            'payment_method' => 'upi',
            'received_at' => now(),
        ]);

        $supplier = Supplier::query()->create(['name' => 'Financial Report Supplier']);
        $purchase = PurchaseOrder::query()->create([
            'purchase_number' => 'RS-FIN-REPORT-PO-01',
            'supplier_id' => $supplier->id,
            'purchased_at' => $today,
            'subtotal' => '40.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '40.00',
            'paid_amount' => '10.00',
            'status' => 'partial',
        ]);
        SupplierPayment::query()->create([
            'purchase_order_id' => $purchase->id,
            'amount' => '10.00',
            'payment_method' => 'bank',
            'paid_at' => now(),
        ]);
        Expense::query()->create([
            'expense_date' => $today,
            'category' => 'Utilities',
            'description' => 'Financial report expense',
            'amount' => '5.00',
            'payment_method' => 'cash',
        ]);

        Sanctum::actingAs($user);
        $this->getJson("/api/v1/reports/financial?from={$today}&to={$today}")
            ->assertOk()
            ->assertJsonPath('data.summary.sales_amount', '120.00')
            ->assertJsonPath('data.summary.sales_paid_on_bills', '30.00')
            ->assertJsonPath('data.summary.purchase_amount', '40.00')
            ->assertJsonPath('data.summary.purchase_paid_on_orders', '10.00')
            ->assertJsonPath('data.summary.customer_payments_received', '30.00')
            ->assertJsonPath('data.summary.supplier_payments_made', '10.00')
            ->assertJsonPath('data.summary.expenses', '5.00')
            ->assertJsonCount(5, 'data.rows');

        Sanctum::actingAs($this->userWithPermissions(['reports.view']));
        $this->getJson("/api/v1/reports/financial?from={$today}&to={$today}")
            ->assertForbidden();
    }

    public function test_inventory_production_party_and_employee_reports_return_database_records(): void
    {
        $permissions = [
            'reports.view', 'inventory.view', 'production.view', 'bills.view',
            'purchases.view', 'customers.view', 'suppliers.view', 'employees.view',
        ];
        Sanctum::actingAs($this->userWithPermissions($permissions));
        $today = now()->toDateString();

        $item = InventoryItem::query()->create([
            'sku' => 'RS-REPORT-STOCK-01',
            'name' => 'Sterling chain',
            'quantity_on_hand' => '1.000',
            'net_weight_on_hand_g' => '18.500',
            'reorder_level' => '2.000',
        ]);
        StockTransaction::query()->create([
            'inventory_item_id' => $item->id,
            'type' => 'opening',
            'quantity_delta' => '1.000',
            'net_weight_delta_g' => '18.500',
            'reference_code' => 'RS-REPORT-OPENING',
        ]);

        $job = ProductionJob::factory()->create([
            'job_number' => 'RS-REPORT-JOB-01',
            'product_name' => 'Silver anklet',
            'status' => 'completed',
            'actual_quantity' => '2.000',
            'actual_net_weight_g' => '23.500',
            'wastage_weight_g' => '0.500',
        ]);

        $customer = Customer::query()->create(['name' => 'Report Customer']);
        SalesBill::query()->create([
            'bill_number' => 'RS-REPORT-SALE-01',
            'customer_id' => $customer->id,
            'billed_at' => $today,
            'subtotal' => '80.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '80.00',
            'paid_amount' => '0.00',
            'status' => 'issued',
        ]);
        $supplier = Supplier::query()->create(['name' => 'Report Supplier']);
        PurchaseOrder::query()->create([
            'purchase_number' => 'RS-REPORT-PURCHASE-01',
            'supplier_id' => $supplier->id,
            'purchased_at' => $today,
            'subtotal' => '45.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '45.00',
            'paid_amount' => '0.00',
            'status' => 'received',
        ]);

        $employee = Employee::query()->create([
            'employee_code' => 'RS-REPORT-EMP-01',
            'name' => 'Report Employee',
            'department' => 'Production',
        ]);
        AttendanceRecord::query()->create([
            'employee_id' => $employee->id,
            'attendance_date' => $today,
            'status' => 'present',
            'check_in_at' => '09:00:00',
        ]);

        $period = "from={$today}&to={$today}";
        $this->getJson("/api/v1/reports/inventory?{$period}")
            ->assertOk()
            ->assertJsonPath('data.summary.movement_count', 1)
            ->assertJsonPath('data.rows.0.sku', 'RS-REPORT-STOCK-01');
        $this->getJson("/api/v1/reports/production?{$period}")
            ->assertOk()
            ->assertJsonPath('data.summary.by_status.completed.jobs', 1)
            ->assertJsonPath('data.rows.0.job_number', $job->job_number);
        $this->getJson("/api/v1/reports/sales?{$period}")
            ->assertOk()
            ->assertJsonPath('data.rows.0.bill_number', 'RS-REPORT-SALE-01');
        $this->getJson("/api/v1/reports/purchases?{$period}")
            ->assertOk()
            ->assertJsonPath('data.rows.0.purchase_number', 'RS-REPORT-PURCHASE-01');
        $this->getJson("/api/v1/reports/customers?{$period}")
            ->assertOk()
            ->assertJsonPath('data.rows.0.customer', 'Report Customer');
        $this->getJson("/api/v1/reports/suppliers?{$period}")
            ->assertOk()
            ->assertJsonPath('data.rows.0.supplier', 'Report Supplier');
        $this->getJson("/api/v1/reports/employees?{$period}")
            ->assertOk()
            ->assertJsonPath('data.summary.attendance_records', 1)
            ->assertJsonPath('data.rows.0.employee', 'Report Employee');
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Report User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Report Role '.uniqid(), 'slug' => 'report-'.uniqid()]);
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
