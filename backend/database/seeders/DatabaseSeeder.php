<?php

namespace Database\Seeders;

use App\Models\InventoryCategory;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        if (app()->environment('production')) {
            $this->command?->warn('Default development data was skipped in production.');

            return;
        }

        $this->seedPermissionsAndRoles();
        $this->seedInventoryCategories();
        $this->seedDevelopmentAdmin();
    }

    private function seedPermissionsAndRoles(): void
    {
        $permissionSlugs = [
            'dashboard.view',
            'inventory.view', 'inventory.create', 'inventory.update', 'inventory.delete', 'inventory.adjust',
            'inventory.categories.manage', 'inventory.rates.view', 'inventory.rates.manage',
            'production.view', 'production.create', 'production.update', 'production.delete',
            'production.materials.manage', 'production.stages.manage',
            'employees.view', 'employees.create', 'employees.update', 'employees.delete', 'employees.salary.view', 'employees.salary.manage',
            'attendance.view', 'attendance.manage',
            'leaves.view', 'leaves.apply', 'leaves.approve',
            'customers.view', 'customers.create', 'customers.update', 'customers.delete',
            'suppliers.view', 'suppliers.create', 'suppliers.update', 'suppliers.delete',
            'purchases.view', 'purchases.create', 'purchases.update', 'purchases.receive', 'purchases.pay',
            'bills.view', 'bills.create', 'bills.update', 'bills.pay',
            'sales_orders.view', 'sales_orders.create', 'sales_orders.update',
            'sales_orders.confirm', 'sales_orders.cancel', 'sales_orders.invoice',
            'finance.view', 'expenses.view', 'expenses.manage',
            'notifications.view', 'notifications.manage',
            'reports.view', 'settings.view', 'settings.manage',
            'users.view', 'users.manage', 'roles.view', 'roles.manage',
            'audit_logs.view',
        ];

        $permissions = collect($permissionSlugs)->mapWithKeys(function (string $slug): array {
            [$module, $operation] = array_pad(explode('.', $slug, 2), 2, 'view');
            $name = str($operation)->replace('_', ' ')->title().' '.str($module)->replace('_', ' ')->title();
            $permission = Permission::query()->updateOrCreate(
                ['slug' => $slug],
                ['name' => $name, 'module' => $module],
            );

            return [$slug => $permission];
        });

        $rolePermissions = [
            'admin' => $permissionSlugs,
            'manager' => array_values(array_diff($permissionSlugs, [
                'users.manage', 'roles.manage', 'settings.manage', 'employees.salary.view', 'employees.salary.manage',
                'audit_logs.view',
            ])),
            'accountant' => [
                'dashboard.view', 'inventory.view', 'customers.view', 'suppliers.view', 'purchases.view', 'purchases.pay',
                'bills.view', 'bills.create', 'bills.update', 'bills.pay', 'finance.view', 'inventory.rates.view', 'expenses.view',
                'expenses.manage', 'reports.view', 'sales_orders.view', 'sales_orders.create',
                'sales_orders.update', 'sales_orders.confirm', 'sales_orders.cancel',
                'sales_orders.invoice',
            ],
            'inventory-manager' => [
                'dashboard.view', 'inventory.view', 'inventory.create', 'inventory.update', 'inventory.adjust',
                'inventory.categories.manage', 'purchases.view', 'purchases.create', 'purchases.update',
                'purchases.receive', 'suppliers.view', 'reports.view',
                'notifications.view',
            ],
            'production-manager' => [
                'dashboard.view', 'inventory.view', 'inventory.adjust', 'production.view', 'production.create',
                'production.update', 'employees.view', 'attendance.view', 'reports.view',
                'production.materials.manage', 'production.stages.manage', 'notifications.view',
            ],
            'employee' => ['leaves.view', 'leaves.apply', 'notifications.view'],
        ];

        $roleNames = [
            'admin' => 'Administrator',
            'manager' => 'Manager',
            'accountant' => 'Accountant',
            'inventory-manager' => 'Inventory Manager',
            'production-manager' => 'Production Manager',
            'employee' => 'Employee',
        ];

        foreach ($rolePermissions as $slug => $slugs) {
            $role = Role::query()->updateOrCreate(
                ['slug' => $slug],
                ['name' => $roleNames[$slug], 'description' => $roleNames[$slug].' access'],
            );
            $role->permissions()->sync($permissions->only($slugs)->pluck('id'));
        }
    }

    private function seedInventoryCategories(): void
    {
        foreach ([
            ['Raw Silver', 'raw-silver'],
            ['Work in Progress', 'work-in-progress'],
            ['Finished Goods', 'finished-goods'],
            ['Consumables', 'consumables'],
        ] as [$name, $slug]) {
            InventoryCategory::query()->updateOrCreate(['slug' => $slug], ['name' => $name]);
        }
    }

    private function seedDevelopmentAdmin(): void
    {
        $email = (string) env('DEMO_ADMIN_EMAIL', 'admin@rajsilver.local');
        $password = (string) env('DEMO_ADMIN_PASSWORD', 'ChangeMe-RS-2026!');
        $admin = User::query()->updateOrCreate(
            ['email' => $email],
            [
                'name' => 'Raj Silver Administrator',
                'password' => $password,
                'is_active' => true,
            ],
        );

        $admin->roles()->syncWithoutDetaching([Role::query()->where('slug', 'admin')->value('id')]);
    }
}
