<?php

namespace App\Services;

use App\Models\InventoryItem;
use App\Models\AppNotification;
use App\Models\Employee;
use App\Models\LeaveRequest;
use App\Models\ProductionJob;
use App\Models\StockTransaction;
use App\Models\User;
use App\Support\FixedDecimal;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class DashboardService
{
    public function __construct(private readonly FinanceService $finance)
    {
    }

    public function summary(User $user): array
    {
        $itemCount = InventoryItem::query()->count();
        $lowStockItems = InventoryItem::query()
            ->whereColumn('quantity_on_hand', '<=', 'reorder_level')
            ->count();
        $activeJobs = ProductionJob::query()
            ->whereIn('status', ['planned', 'in_progress', 'quality_check'])
            ->count();
        $completedThisMonth = ProductionJob::query()
            ->where('status', 'completed')
            ->whereMonth('completed_at', now()->month)
            ->whereYear('completed_at', now()->year)
            ->count();

        $summary = [
            'inventory' => [
                'items' => $itemCount,
                'low_stock_items' => $lowStockItems,
                // Cast to a decimal string so the transport never serializes weight as a float.
                'net_weight_on_hand_g' => FixedDecimal::format(DB::selectOne(
                    'SELECT CAST(COALESCE(SUM(net_weight_on_hand_g), 0) AS DECIMAL(16, 3)) AS value FROM inventory_items WHERE deleted_at IS NULL',
                )->value, 3),
            ],
            'production' => [
                'active_jobs' => $activeJobs,
                'completed_this_month' => $completedThisMonth,
            ],
        ];

        if ($user->hasPermissionTo('employees.view')) {
            $summary['workforce'] = [
                'active_employees' => Employee::query()->where('employment_status', 'active')->count(),
            ];
        }

        if ($user->hasPermissionTo('leaves.approve')) {
            $summary['leaves'] = [
                'pending_requests' => LeaveRequest::query()->where('status', 'pending')->count(),
            ];
        }

        if ($user->hasPermissionTo('finance.view')) {
            $finance = $this->finance->summary();
            $summary['finance'] = [
                'receivables' => $finance['receivables'],
                'payables' => $finance['payables'],
                'sales_this_month' => $finance['sales_this_month'],
                'purchases_this_month' => $finance['purchases_this_month'],
            ];
        }

        if ($user->hasPermissionTo('notifications.view')) {
            $summary['notifications'] = [
                'unread_count' => AppNotification::query()
                    ->visibleTo($user)
                    ->whereNull('read_at')
                    ->count(),
            ];
        }

        $recentPermissions = [
            'inventory.view', 'finance.view', 'bills.view', 'purchases.view', 'expenses.view',
        ];
        if (collect($recentPermissions)->contains(fn (string $permission): bool => $user->hasPermissionTo($permission))) {
            $summary['recent_transactions'] = $this->recentTransactions($user);
        }

        return $summary;
    }

    /** @return array<int, array<string, mixed>> */
    private function recentTransactions(User $user): array
    {
        $transactions = [];

        if ($user->hasPermissionTo('inventory.view')) {
            foreach (StockTransaction::query()
                ->with('item:id,name,sku')
                ->latest('created_at')
                ->limit(5)
                ->get() as $transaction) {
                $itemName = $transaction->item?->name ?? 'Archived item';
                $transactions[] = [
                    'id' => 'stock_movement:'.$transaction->id,
                    'source_type' => 'stock_movement',
                    'type' => $transaction->type,
                    'title' => $itemName,
                    'item_name' => $itemName,
                    'details' => str($transaction->type)->replace('_', ' ')->toString(),
                    'amount' => null,
                    'quantity_delta' => $transaction->quantity_delta,
                    'net_weight_delta_g' => $transaction->net_weight_delta_g,
                    'created_at' => $transaction->created_at?->toISOString(),
                ];
            }
        }

        $canViewFinanceSources = collect(['bills.view', 'purchases.view', 'expenses.view'])
            ->contains(fn (string $permission): bool => $user->hasPermissionTo($permission));
        if ($canViewFinanceSources) {
            foreach ($this->finance->transactions($user, ['page' => 1, 'per_page' => 5])->items() as $transaction) {
                $sourceType = (string) $transaction->source_type;
                $description = trim((string) ($transaction->description ?? ''));
                $title = match ($sourceType) {
                    'customer_payment' => 'Customer payment received',
                    'supplier_payment' => 'Supplier payment made',
                    'expense' => $description !== '' ? $description : 'Expense',
                    default => str($sourceType)->replace('_', ' ')->title()->toString(),
                };
                $details = array_values(array_filter([
                    trim((string) ($transaction->party_name ?? '')),
                    $sourceType === 'expense' ? trim((string) ($transaction->category ?? '')) : '',
                ], fn (string $value): bool => $value !== ''));
                $transactions[] = [
                    'id' => $sourceType.':'.$transaction->source_id,
                    'source_type' => $sourceType,
                    'type' => $sourceType,
                    'title' => $title,
                    'details' => implode(' - ', $details),
                    'amount' => FixedDecimal::format($transaction->amount, 2),
                    'quantity_delta' => null,
                    'net_weight_delta_g' => null,
                    'created_at' => Carbon::parse($transaction->occurred_at)->toISOString(),
                ];
            }
        }

        if ($user->hasPermissionTo('bills.view')) {
            $bills = DB::table('sales_bills')
                ->join('customers', 'customers.id', '=', 'sales_bills.customer_id')
                ->whereNull('sales_bills.deleted_at')
                ->where('sales_bills.status', '<>', 'void')
                ->orderByDesc('sales_bills.created_at')
                ->orderByDesc('sales_bills.id')
                ->limit(5)
                ->get([
                    'sales_bills.id', 'sales_bills.bill_number', 'sales_bills.total_amount',
                    'sales_bills.created_at', 'customers.name as customer_name',
                ]);

            foreach ($bills as $bill) {
                $transactions[] = [
                    'id' => 'sales_invoice:'.$bill->id,
                    'source_type' => 'sales_invoice',
                    'type' => 'sales_invoice',
                    'title' => 'Invoice '.$bill->bill_number,
                    'details' => (string) $bill->customer_name,
                    'amount' => FixedDecimal::format($bill->total_amount, 2),
                    'quantity_delta' => null,
                    'net_weight_delta_g' => null,
                    'created_at' => Carbon::parse($bill->created_at)->toISOString(),
                ];
            }
        }

        if ($user->hasPermissionTo('purchases.view')) {
            $purchases = DB::table('purchase_orders')
                ->join('suppliers', 'suppliers.id', '=', 'purchase_orders.supplier_id')
                ->whereNull('purchase_orders.deleted_at')
                ->where('purchase_orders.order_status', 'received')
                ->where('purchase_orders.status', '<>', 'void')
                ->orderByDesc('purchase_orders.created_at')
                ->orderByDesc('purchase_orders.id')
                ->limit(5)
                ->get([
                    'purchase_orders.id', 'purchase_orders.purchase_number', 'purchase_orders.total_amount',
                    'purchase_orders.created_at', 'suppliers.name as supplier_name',
                ]);

            foreach ($purchases as $purchase) {
                $transactions[] = [
                    'id' => 'purchase_receipt:'.$purchase->id,
                    'source_type' => 'purchase_receipt',
                    'type' => 'purchase_receipt',
                    'title' => 'Purchase received '.$purchase->purchase_number,
                    'details' => (string) $purchase->supplier_name,
                    'amount' => FixedDecimal::format($purchase->total_amount, 2),
                    'quantity_delta' => null,
                    'net_weight_delta_g' => null,
                    'created_at' => Carbon::parse($purchase->created_at)->toISOString(),
                ];
            }
        }

        usort($transactions, static function (array $left, array $right): int {
            $timeOrder = strcmp((string) $right['created_at'], (string) $left['created_at']);

            return $timeOrder !== 0 ? $timeOrder : strcmp((string) $right['id'], (string) $left['id']);
        });

        return array_slice($transactions, 0, 5);
    }
}
