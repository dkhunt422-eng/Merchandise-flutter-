<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AuditLogController;
use App\Http\Controllers\Api\AttendanceController;
use App\Http\Controllers\Api\CustomerController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\EmployeeController;
use App\Http\Controllers\Api\FinanceController;
use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\InventoryController;
use App\Http\Controllers\Api\InventoryCategoryController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\LeaveController;
use App\Http\Controllers\Api\PasswordResetController;
use App\Http\Controllers\Api\PurchaseController;
use App\Http\Controllers\Api\ProductionJobController;
use App\Http\Controllers\Api\RoleController;
use App\Http\Controllers\Api\ReportsController;
use App\Http\Controllers\Api\SalesBillController;
use App\Http\Controllers\Api\SalesOrderController;
use App\Http\Controllers\Api\SettingsController;
use App\Http\Controllers\Api\SupplierController;
use App\Http\Controllers\Api\UserController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->middleware('throttle:60,1')->group(function (): void {
    Route::get('/health', HealthController::class)->name('health');
    Route::post('/login', [AuthController::class, 'login']);
    Route::post('/forgot-password', [PasswordResetController::class, 'forgot'])->middleware('throttle:5,1');
    Route::post('/reset-password', [PasswordResetController::class, 'reset'])->middleware('throttle:5,1');

    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::get('/me', [AuthController::class, 'me']);
        Route::post('/change-password', [AuthController::class, 'changePassword']);
        Route::get('/audit-logs', [AuditLogController::class, 'index'])
            ->middleware('can:viewAny,App\\Models\\AuditLog');
        Route::get('/settings/business-profile', [SettingsController::class, 'businessProfile'])
            ->middleware('permission:settings.view,settings.manage');
        Route::put('/settings/business-profile', [SettingsController::class, 'updateBusinessProfile'])
            ->middleware('permission:settings.manage');
        Route::get('/settings/preferences', [SettingsController::class, 'preferences']);
        Route::put('/settings/preferences', [SettingsController::class, 'updatePreferences']);
        Route::get('/dashboard', DashboardController::class)
            ->middleware('permission:dashboard.view');
        Route::get('/reports/{report}', [ReportsController::class, 'show'])
            ->middleware('permission:reports.view');

        Route::get('/users', [UserController::class, 'index'])->middleware('can:viewAny,App\\Models\\User');
        Route::post('/users', [UserController::class, 'store'])->middleware('can:create,App\\Models\\User');
        Route::get('/users/{user}', [UserController::class, 'show'])->middleware('can:view,user');
        Route::put('/users/{user}', [UserController::class, 'update'])->middleware('can:update,user');
        Route::delete('/users/{user}', [UserController::class, 'destroy'])->middleware('can:delete,user');

        Route::get('/roles', [RoleController::class, 'index'])->middleware('can:viewAny,App\\Models\\Role');
        Route::get('/permissions', [RoleController::class, 'permissions'])->middleware('permission:roles.view,roles.manage');
        Route::post('/roles', [RoleController::class, 'store'])->middleware('can:create,App\\Models\\Role');
        Route::get('/roles/{role}', [RoleController::class, 'show'])->middleware('can:view,role');
        Route::put('/roles/{role}', [RoleController::class, 'update'])->middleware('can:update,role');
        Route::delete('/roles/{role}', [RoleController::class, 'destroy'])->middleware('can:delete,role');

        Route::get('/inventory/categories', [InventoryCategoryController::class, 'index'])
            ->middleware('can:viewAny,App\\Models\\InventoryCategory');
        Route::post('/inventory/categories', [InventoryCategoryController::class, 'store'])
            ->middleware('can:create,App\\Models\\InventoryCategory');
        Route::put('/inventory/categories/{inventoryCategory}', [InventoryCategoryController::class, 'update'])
            ->middleware('can:update,inventoryCategory');
        Route::delete('/inventory/categories/{inventoryCategory}', [InventoryCategoryController::class, 'destroy'])
            ->middleware('can:delete,inventoryCategory');
        Route::get('/inventory', [InventoryController::class, 'index'])
            ->middleware('can:viewAny,App\\Models\\InventoryItem');
        Route::post('/inventory', [InventoryController::class, 'store'])
            ->middleware('can:create,App\\Models\\InventoryItem');
        Route::get('/inventory/{inventoryItem}', [InventoryController::class, 'show'])
            ->middleware('can:view,inventoryItem');
        Route::put('/inventory/{inventoryItem}', [InventoryController::class, 'update'])
            ->middleware('can:update,inventoryItem');
        Route::delete('/inventory/{inventoryItem}', [InventoryController::class, 'destroy'])
            ->middleware('can:delete,inventoryItem');
        Route::get('/inventory/{inventoryItem}/transactions', [InventoryController::class, 'transactions'])
            ->middleware('can:view,inventoryItem');
        Route::post('/inventory/{inventoryItem}/adjustments', [InventoryController::class, 'adjust'])
            ->middleware('can:adjust,inventoryItem');

        Route::get('/customers', [CustomerController::class, 'index'])->middleware('can:viewAny,App\\Models\\Customer');
        Route::post('/customers', [CustomerController::class, 'store'])->middleware('can:create,App\\Models\\Customer');
        Route::get('/customers/{customer}', [CustomerController::class, 'show'])->middleware('can:view,customer');
        Route::get('/customers/{customer}/account', [CustomerController::class, 'account'])->middleware('can:view,customer');
        Route::get('/customers/{customer}/history', [CustomerController::class, 'history'])->middleware('can:view,customer');
        Route::put('/customers/{customer}', [CustomerController::class, 'update'])->middleware('can:update,customer');
        Route::delete('/customers/{customer}', [CustomerController::class, 'destroy'])->middleware('can:delete,customer');

        Route::get('/suppliers', [SupplierController::class, 'index'])->middleware('can:viewAny,App\\Models\\Supplier');
        Route::post('/suppliers', [SupplierController::class, 'store'])->middleware('can:create,App\\Models\\Supplier');
        Route::get('/suppliers/{supplier}', [SupplierController::class, 'show'])->middleware('can:view,supplier');
        Route::get('/suppliers/{supplier}/account', [SupplierController::class, 'account'])->middleware('can:view,supplier');
        Route::get('/suppliers/{supplier}/history', [SupplierController::class, 'history'])->middleware('can:view,supplier');
        Route::put('/suppliers/{supplier}', [SupplierController::class, 'update'])->middleware('can:update,supplier');
        Route::delete('/suppliers/{supplier}', [SupplierController::class, 'destroy'])->middleware('can:delete,supplier');

        Route::get('/bills', [SalesBillController::class, 'index'])->middleware('can:viewAny,App\\Models\\SalesBill');
        Route::post('/bills', [SalesBillController::class, 'store'])->middleware('can:create,App\\Models\\SalesBill');
        Route::get('/bills/{bill}', [SalesBillController::class, 'show'])->middleware('can:view,bill');
        Route::put('/bills/{bill}', [SalesBillController::class, 'update'])->middleware('can:update,bill');
        Route::delete('/bills/{bill}', [SalesBillController::class, 'destroy'])->middleware('can:delete,bill');
        Route::post('/bills/{bill}/payments', [SalesBillController::class, 'payment'])->middleware('can:receivePayment,bill');

        Route::get('/sales-orders', [SalesOrderController::class, 'index'])->middleware('can:viewAny,App\\Models\\SalesOrder');
        Route::post('/sales-orders', [SalesOrderController::class, 'store'])->middleware('can:create,App\\Models\\SalesOrder');
        Route::get('/sales-orders/{salesOrder}', [SalesOrderController::class, 'show'])->middleware('can:view,salesOrder');
        Route::put('/sales-orders/{salesOrder}', [SalesOrderController::class, 'update'])->middleware('can:update,salesOrder');
        Route::delete('/sales-orders/{salesOrder}', [SalesOrderController::class, 'destroy'])->middleware('can:delete,salesOrder');
        Route::post('/sales-orders/{salesOrder}/confirm', [SalesOrderController::class, 'confirm'])->middleware('can:confirm,salesOrder');
        Route::post('/sales-orders/{salesOrder}/cancel', [SalesOrderController::class, 'cancel'])->middleware('can:cancel,salesOrder');
        Route::post('/sales-orders/{salesOrder}/invoice', [SalesOrderController::class, 'invoice'])
            ->middleware('can:invoice,salesOrder');

        Route::get('/purchases', [PurchaseController::class, 'index'])->middleware('can:viewAny,App\\Models\\PurchaseOrder');
        Route::post('/purchases', [PurchaseController::class, 'store'])->middleware('can:create,App\\Models\\PurchaseOrder');
        Route::get('/purchases/{purchase}', [PurchaseController::class, 'show'])->middleware('can:view,purchase');
        Route::put('/purchases/{purchase}', [PurchaseController::class, 'update'])->middleware('can:update,purchase');
        Route::delete('/purchases/{purchase}', [PurchaseController::class, 'destroy'])->middleware('can:delete,purchase');
        Route::post('/purchases/{purchase}/order', [PurchaseController::class, 'order'])->middleware('can:placeOrder,purchase');
        Route::post('/purchases/{purchase}/receive', [PurchaseController::class, 'receive'])->middleware('can:receive,purchase');
        Route::post('/purchases/{purchase}/payments', [PurchaseController::class, 'payment'])->middleware('can:pay,purchase');

        Route::get('/finance/summary', [FinanceController::class, 'summary'])->middleware('permission:finance.view');
        Route::get('/finance/transactions', [FinanceController::class, 'transactions'])->middleware('permission:finance.view');
        Route::get('/expenses', [FinanceController::class, 'expenses'])->middleware('can:viewAny,App\\Models\\Expense');
        Route::post('/expenses', [FinanceController::class, 'store'])->middleware('can:create,App\\Models\\Expense');
        Route::get('/expenses/{expense}', [FinanceController::class, 'show'])->middleware('can:view,expense');
        Route::put('/expenses/{expense}', [FinanceController::class, 'update'])->middleware('can:update,expense');
        Route::delete('/expenses/{expense}', [FinanceController::class, 'destroy'])->middleware('can:delete,expense');

        Route::get('/notifications', [NotificationController::class, 'index'])->middleware('can:viewAny,App\\Models\\AppNotification');
        Route::post('/notifications', [NotificationController::class, 'store'])->middleware('can:create,App\\Models\\AppNotification');
        Route::post('/notifications/read-all', [NotificationController::class, 'markAllRead'])->middleware('can:viewAny,App\\Models\\AppNotification');
        Route::delete('/notifications/read', [NotificationController::class, 'clearRead'])->middleware('can:viewAny,App\\Models\\AppNotification');
        Route::post('/notifications/{notification}/read', [NotificationController::class, 'markRead'])->middleware('can:read,notification');
        Route::delete('/notifications/{notification}', [NotificationController::class, 'dismiss'])->middleware('can:dismiss,notification');

        Route::get('/employees', [EmployeeController::class, 'index'])->middleware('can:viewAny,App\\Models\\Employee');
        Route::post('/employees', [EmployeeController::class, 'store'])->middleware('can:create,App\\Models\\Employee');
        Route::get('/employees/{employee}', [EmployeeController::class, 'show'])->middleware('can:view,employee');
        Route::put('/employees/{employee}', [EmployeeController::class, 'update'])->middleware('can:update,employee');
        Route::delete('/employees/{employee}', [EmployeeController::class, 'destroy'])->middleware('can:delete,employee');

        Route::get('/attendance', [AttendanceController::class, 'index'])->middleware('can:viewAny,App\\Models\\AttendanceRecord');
        Route::post('/attendance', [AttendanceController::class, 'store'])->middleware('can:create,App\\Models\\AttendanceRecord');

        Route::get('/leaves', [LeaveController::class, 'index'])->middleware('can:viewAny,App\\Models\\LeaveRequest');
        Route::post('/leaves', [LeaveController::class, 'store'])->middleware('can:create,App\\Models\\LeaveRequest');
        Route::put('/leaves/{leave}', [LeaveController::class, 'update'])->middleware('can:update,leave');
        Route::post('/leaves/{leave}/approve', [LeaveController::class, 'approve'])->middleware('can:approve,leave');
        Route::post('/leaves/{leave}/reject', [LeaveController::class, 'reject'])->middleware('can:reject,leave');

        Route::get('/production/jobs', [ProductionJobController::class, 'index'])->middleware('can:viewAny,App\\Models\\ProductionJob');
        Route::post('/production/jobs', [ProductionJobController::class, 'store'])->middleware('can:create,App\\Models\\ProductionJob');
        Route::get('/production/jobs/{job}', [ProductionJobController::class, 'show'])->middleware('can:view,job');
        Route::put('/production/jobs/{job}', [ProductionJobController::class, 'update'])->middleware('can:update,job');
        Route::delete('/production/jobs/{job}', [ProductionJobController::class, 'destroy'])->middleware('can:delete,job');
        Route::post('/production/jobs/{job}/materials', [ProductionJobController::class, 'allocate'])->middleware('can:manageMaterials,job');
        Route::post('/production/jobs/{job}/materials/{material}/consumption', [ProductionJobController::class, 'recordUse'])->middleware('can:manageMaterials,job');
        Route::post('/production/jobs/{job}/status', [ProductionJobController::class, 'status'])->middleware('can:update,job');
        Route::put('/production/jobs/{job}/stages/{stage}', [ProductionJobController::class, 'updateStage'])->middleware('can:manageStages,job');
        Route::post('/production/jobs/{job}/complete', [ProductionJobController::class, 'complete'])->middleware('can:manageMaterials,job');
    });
});
