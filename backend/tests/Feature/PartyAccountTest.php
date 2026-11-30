<?php

namespace Tests\Feature;

use App\Models\Customer;
use App\Models\CustomerPayment;
use App\Models\Permission;
use App\Models\PurchaseOrder;
use App\Models\Role;
use App\Models\SalesBill;
use App\Models\SalesOrder;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PartyAccountTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_account_returns_real_balances_and_paginated_history(): void
    {
        $user = $this->userWithPermissions([
            'customers.view', 'bills.view', 'sales_orders.view',
        ]);
        Sanctum::actingAs($user);
        $customer = Customer::query()->create(['name' => 'Anita Jewellers']);
        $bill = SalesBill::query()->create([
            'bill_number' => 'RS-CUSTOMER-01',
            'customer_id' => $customer->id,
            'billed_at' => '2026-11-12',
            'subtotal' => '900.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '900.00',
            'paid_amount' => '250.00',
            'status' => 'partial',
        ]);
        CustomerPayment::query()->create([
            'sales_bill_id' => $bill->id,
            'amount' => '250.00',
            'payment_method' => 'upi',
            'received_at' => '2026-11-13 10:00:00',
        ]);
        SalesBill::query()->create([
            'bill_number' => 'RS-CUSTOMER-VOID',
            'customer_id' => $customer->id,
            'billed_at' => '2026-10-31',
            'subtotal' => '400.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '400.00',
            'paid_amount' => '0.00',
            'status' => 'void',
        ]);
        SalesOrder::query()->create([
            'order_number' => 'RS-ORDER-01',
            'customer_id' => $customer->id,
            'order_date' => '2026-11-10',
            'subtotal' => '500.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '500.00',
            'status' => 'confirmed',
        ]);

        $this->getJson("/api/v1/customers/{$customer->id}/account")
            ->assertOk()
            ->assertJsonPath('data.billing.bill_count', 1)
            ->assertJsonPath('data.billing.total_amount', '900.00')
            ->assertJsonPath('data.billing.paid_amount', '250.00')
            ->assertJsonPath('data.billing.outstanding_balance', '650.00')
            ->assertJsonPath('data.billing.payment_total', '250.00')
            ->assertJsonPath('data.orders.order_count', 1)
            ->assertJsonPath('data.orders.by_status.confirmed', 1);

        $this->getJson("/api/v1/customers/{$customer->id}/history?type=bills")
            ->assertOk()
            ->assertJsonPath('data.0.bill_number', 'RS-CUSTOMER-01')
            ->assertJsonPath('data.0.balance_due', '650.00')
            ->assertJsonPath('data.1.bill_number', 'RS-CUSTOMER-VOID')
            ->assertJsonPath('data.1.balance_due', '0.00');
        $this->getJson("/api/v1/customers/{$customer->id}/history?type=payments")
            ->assertOk()
            ->assertJsonPath('data.0.bill_number', 'RS-CUSTOMER-01')
            ->assertJsonPath('data.0.payment_method', 'upi');
        $this->getJson("/api/v1/customers/{$customer->id}/history?type=orders")
            ->assertOk()
            ->assertJsonPath('data.0.order_number', 'RS-ORDER-01');
    }

    public function test_customer_financial_history_requires_bill_permission(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['customers.view']));
        $customer = Customer::query()->create(['name' => 'Private Account']);

        $this->getJson("/api/v1/customers/{$customer->id}/account")
            ->assertOk()
            ->assertJsonMissingPath('data.billing');
        $this->getJson("/api/v1/customers/{$customer->id}/history?type=bills")
            ->assertForbidden();
        $this->getJson("/api/v1/customers/{$customer->id}/history?type=payments")
            ->assertForbidden();
    }

    public function test_supplier_account_returns_balance_and_payment_history(): void
    {
        Sanctum::actingAs($this->userWithPermissions(['suppliers.view', 'purchases.view']));
        $supplier = Supplier::query()->create(['name' => 'Silver Traders']);
        $purchase = PurchaseOrder::query()->create([
            'purchase_number' => 'RS-PURCHASE-01',
            'supplier_id' => $supplier->id,
            'purchased_at' => '2026-11-08',
            'subtotal' => '1200.00',
            'discount_amount' => '0.00',
            'tax_percent' => '0.000',
            'tax_amount' => '0.00',
            'total_amount' => '1200.00',
            'paid_amount' => '700.00',
            'status' => 'partial',
        ]);
        SupplierPayment::query()->create([
            'purchase_order_id' => $purchase->id,
            'amount' => '700.00',
            'payment_method' => 'bank',
            'paid_at' => '2026-11-09 12:00:00',
        ]);

        $this->getJson("/api/v1/suppliers/{$supplier->id}/account")
            ->assertOk()
            ->assertJsonPath('data.purchase_count', 1)
            ->assertJsonPath('data.total_amount', '1200.00')
            ->assertJsonPath('data.outstanding_balance', '500.00')
            ->assertJsonPath('data.payment_total', '700.00');
        $this->getJson("/api/v1/suppliers/{$supplier->id}/history?type=purchases")
            ->assertOk()
            ->assertJsonPath('data.0.purchase_number', 'RS-PURCHASE-01')
            ->assertJsonPath('data.0.balance_due', '500.00');
        $this->getJson("/api/v1/suppliers/{$supplier->id}/history?type=payments")
            ->assertOk()
            ->assertJsonPath('data.0.purchase_number', 'RS-PURCHASE-01')
            ->assertJsonPath('data.0.payment_method', 'bank');
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Account User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create([
            'name' => 'Account Role '.uniqid(),
            'slug' => 'account-'.uniqid(),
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
