<?php

namespace Tests\Feature;

use App\Models\AppNotification;
use App\Models\AttendanceRecord;
use App\Models\Customer;
use App\Models\Employee;
use App\Models\Expense;
use App\Models\InventoryCategory;
use App\Models\InventoryItem;
use App\Models\LeaveRequest;
use App\Models\Permission;
use App\Models\ProductionJob;
use App\Models\PurchaseOrder;
use App\Models\Role;
use App\Models\SalesBill;
use App\Models\SalesOrder;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FactoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_business_factories_create_valid_records_and_relationships(): void
    {
        $user = User::factory()->create();
        $role = Role::factory()->create();
        $permission = Permission::factory()->create();
        $user->roles()->attach($role->id);
        $role->permissions()->attach($permission->id);

        $category = InventoryCategory::factory()->create();
        $item = InventoryItem::factory()->create(['category_id' => $category->id]);
        $customer = Customer::factory()->create();
        $supplier = Supplier::factory()->create();
        $employee = Employee::factory()->create(['user_id' => $user->id]);
        $attendance = AttendanceRecord::factory()->create(['employee_id' => $employee->id]);
        $leave = LeaveRequest::factory()->create(['employee_id' => $employee->id]);
        $job = ProductionJob::factory()->create();
        $order = SalesOrder::factory()->create(['customer_id' => $customer->id]);
        $bill = SalesBill::factory()->create(['customer_id' => $customer->id]);
        $purchase = PurchaseOrder::factory()->create(['supplier_id' => $supplier->id]);
        $expense = Expense::factory()->create(['created_by' => $user->id]);
        $notification = AppNotification::factory()->create([
            'user_id' => $user->id,
            'created_by' => $user->id,
        ]);

        $this->assertDatabaseHas('inventory_items', [
            'id' => $item->id,
            'category_id' => $category->id,
            'quantity_on_hand' => '0.000',
        ]);
        $this->assertDatabaseHas('attendance_records', [
            'id' => $attendance->id,
            'employee_id' => $employee->id,
        ]);
        $this->assertDatabaseHas('leave_requests', [
            'id' => $leave->id,
            'employee_id' => $employee->id,
            'status' => 'pending',
        ]);
        $this->assertDatabaseHas('sales_orders', ['id' => $order->id, 'customer_id' => $customer->id]);
        $this->assertDatabaseHas('sales_bills', ['id' => $bill->id, 'customer_id' => $customer->id]);
        $this->assertDatabaseHas('purchase_orders', ['id' => $purchase->id, 'supplier_id' => $supplier->id]);
        $this->assertDatabaseHas('production_jobs', ['id' => $job->id, 'status' => 'planned']);
        $this->assertDatabaseHas('expenses', ['id' => $expense->id, 'created_by' => $user->id]);
        $this->assertDatabaseHas('notifications', ['id' => $notification->id, 'user_id' => $user->id]);
        $this->assertTrue($user->roles()->exists());
        $this->assertTrue($role->permissions()->exists());
    }
}
