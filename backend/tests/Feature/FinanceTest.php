<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\CustomerPayment;
use App\Models\Expense;
use App\Models\Permission;
use App\Models\PurchaseOrder;
use App\Models\Role;
use App\Models\SalesBill;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FinanceTest extends TestCase
{
    use RefreshDatabase;

    public function test_expense_crud_and_financial_summary_use_persisted_decimal_records(): void
    {
        Sanctum::actingAs($this->userWithPermissions([
            'finance.view', 'expenses.view', 'expenses.manage',
        ]));

        $expense = $this->postJson('/api/v1/expenses', [
            'expense_date' => now()->toDateString(),
            'category' => 'Utilities',
            'description' => 'Workshop electricity',
            'amount' => '1250.75',
            'payment_method' => 'bank',
            'reference' => 'UTL-2026-11',
        ])->assertCreated()
            ->assertJsonPath('data.amount', '1250.75')
            ->assertJsonPath('data.category', 'Utilities')
            ->json('data.id');

        $this->getJson('/api/v1/finance/summary')
            ->assertOk()
            ->assertJsonPath('data.expenses_this_month', '1250.75')
            ->assertJsonPath('data.receivables', '0.00')
            ->assertJsonPath('data.payables', '0.00');

        $this->getJson('/api/v1/expenses?q=electricity')
            ->assertOk()->assertJsonPath('data.0.id', $expense);
        $this->putJson("/api/v1/expenses/{$expense}", [
            'expense_date' => now()->toDateString(),
            'category' => 'Utilities',
            'description' => 'Workshop electricity and water',
            'amount' => '1300.00',
            'payment_method' => 'upi',
        ])->assertOk()->assertJsonPath('data.amount', '1300.00');

        $this->deleteJson("/api/v1/expenses/{$expense}")->assertOk();
        $this->getJson('/api/v1/finance/summary')
            ->assertOk()->assertJsonPath('data.expenses_this_month', '0.00');
    }

    public function test_expense_amount_must_be_positive_and_permissions_are_enforced(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['expenses.view']));
        $this->postJson('/api/v1/expenses', [
            'expense_date' => now()->toDateString(),
            'category' => 'Utilities',
            'description' => 'Invalid amount',
            'amount' => '0.00',
            'payment_method' => 'cash',
        ])->assertForbidden();

        Sanctum::actingAs($this->userWithPermissions(['expenses.manage']));
        $this->postJson('/api/v1/expenses', [
            'expense_date' => now()->toDateString(),
            'category' => 'Utilities',
            'description' => 'Invalid amount',
            'amount' => '0.00',
            'payment_method' => 'cash',
        ])->assertUnprocessable();
    }

    public function test_finance_month_summary_includes_records_on_the_last_day(): void
    {
        Carbon::setTestNow('2026-05-15 12:00:00');

        try {
            $user = $this->userWithPermissions(['finance.view']);
            $customer = Customer::query()->create(['name' => 'Month End Customer']);
            $bill = SalesBill::query()->create([
                'bill_number' => 'RS-MONTH-END-SALE',
                'customer_id' => $customer->id,
                'billed_at' => '2026-05-31',
                'subtotal' => '10.00',
                'total_amount' => '10.00',
                'status' => 'issued',
            ]);
            CustomerPayment::query()->create([
                'sales_bill_id' => $bill->id,
                'amount' => '1.00',
                'payment_method' => 'cash',
                'received_at' => '2026-05-31 23:59:59',
            ]);
            $supplier = Supplier::query()->create(['name' => 'Month End Supplier']);
            $purchase = PurchaseOrder::query()->create([
                'purchase_number' => 'RS-MONTH-END-PURCHASE',
                'supplier_id' => $supplier->id,
                'purchased_at' => '2026-05-31',
                'subtotal' => '20.00',
                'total_amount' => '20.00',
                'status' => 'received',
            ]);
            SupplierPayment::query()->create([
                'purchase_order_id' => $purchase->id,
                'amount' => '2.00',
                'payment_method' => 'bank',
                'paid_at' => '2026-05-31 23:59:59',
            ]);
            Expense::query()->create([
                'expense_date' => '2026-05-31',
                'category' => 'Utilities',
                'description' => 'Month end expense',
                'amount' => '3.00',
                'payment_method' => 'cash',
            ]);

            Sanctum::actingAs($user);
            $this->getJson('/api/v1/finance/summary')
                ->assertOk()
                ->assertJsonPath('data.sales_this_month', '10.00')
                ->assertJsonPath('data.purchases_this_month', '20.00')
                ->assertJsonPath('data.customer_payments_this_month', '1.00')
                ->assertJsonPath('data.supplier_payments_this_month', '2.00')
                ->assertJsonPath('data.expenses_this_month', '3.00');
        } finally {
            Carbon::setTestNow();
        }
    }

    public function test_finance_transaction_history_combines_filters_and_scopes_payment_details(): void
    {
        $financeUser = $this->userWithPermissions([
            'finance.view', 'bills.view', 'purchases.view', 'expenses.view',
        ]);
        $customer = Customer::query()->create(['name' => 'Finance History Jewellers']);
        $bill = SalesBill::query()->create([
            'bill_number' => 'FIN-HISTORY-BILL-001',
            'customer_id' => $customer->id,
            'billed_at' => now()->toDateString(),
            'subtotal' => '50.25',
            'total_amount' => '50.25',
            'paid_amount' => '50.25',
            'status' => 'paid',
        ]);
        CustomerPayment::query()->create([
            'sales_bill_id' => $bill->id,
            'amount' => '50.25',
            'payment_method' => 'upi',
            'received_at' => now(),
        ]);

        $supplier = Supplier::query()->create(['name' => 'Finance History Supplier']);
        $purchase = PurchaseOrder::query()->create([
            'purchase_number' => 'FIN-HISTORY-PUR-001',
            'supplier_id' => $supplier->id,
            'purchased_at' => now()->toDateString(),
            'subtotal' => '30.00',
            'total_amount' => '30.00',
            'paid_amount' => '30.00',
            'status' => 'paid',
        ]);
        SupplierPayment::query()->create([
            'purchase_order_id' => $purchase->id,
            'amount' => '30.00',
            'payment_method' => 'bank',
            'paid_at' => now(),
        ]);

        Expense::query()->create([
            'expense_date' => now()->toDateString(),
            'category' => 'Workshop',
            'description' => 'Polishing supplies',
            'amount' => '12.50',
            'payment_method' => 'cash',
        ]);
        Expense::query()->create([
            'expense_date' => now()->subDay()->toDateString(),
            'category' => 'Workshop',
            'description' => 'Older workshop expense',
            'amount' => '5.00',
            'payment_method' => 'cash',
        ]);

        Sanctum::actingAs($financeUser);
        $this->getJson('/api/v1/finance/transactions?from='.now()->toDateString().'&to='.now()->toDateString())
            ->assertOk()
            ->assertJsonCount(3, 'data')
            ->assertJsonFragment([
                'source_type' => 'customer_payment',
                'direction' => 'income',
                'amount' => '50.25',
                'party_name' => 'Finance History Jewellers',
            ])
            ->assertJsonFragment([
                'source_type' => 'supplier_payment',
                'direction' => 'outflow',
                'amount' => '30.00',
                'party_name' => 'Finance History Supplier',
            ])
            ->assertJsonFragment([
                'source_type' => 'expense',
                'direction' => 'outflow',
                'amount' => '12.50',
                'description' => 'Polishing supplies',
            ]);

        $this->getJson('/api/v1/finance/transactions?to='.now()->toDateString())
            ->assertOk()
            ->assertJsonCount(4, 'data');

        $this->getJson('/api/v1/finance/transactions?direction=income&q=History%20Jewellers')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.source_type', 'customer_payment');

        $this->getJson('/api/v1/finance/transactions?per_page=2')
            ->assertOk()
            ->assertJsonPath('meta.total', 4)
            ->assertJsonPath('meta.per_page', 2)
            ->assertJsonCount(2, 'data');

        Sanctum::actingAs($this->userWithPermissions(['finance.view', 'bills.view']));
        $this->getJson('/api/v1/finance/transactions')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.source_type', 'customer_payment');

        Sanctum::actingAs($this->userWithPermissions(['finance.view']));
        $this->getJson('/api/v1/finance/transactions')
            ->assertOk()
            ->assertJsonCount(0, 'data');

        Sanctum::actingAs($this->userWithPermissions([]));
        $this->getJson('/api/v1/finance/transactions')->assertForbidden();
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Finance Manager',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Finance Role '.uniqid(), 'slug' => 'finance-'.uniqid()]);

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
