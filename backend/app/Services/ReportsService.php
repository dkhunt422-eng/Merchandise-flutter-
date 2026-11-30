<?php

namespace App\Services;

use App\Models\AttendanceRecord;
use App\Models\CustomerPayment;
use App\Models\Employee;
use App\Models\Expense;
use App\Models\InventoryItem;
use App\Models\ProductionJob;
use App\Models\PurchaseOrder;
use App\Models\SalesBill;
use App\Models\StockTransaction;
use App\Models\SupplierPayment;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Support\Facades\DB;

class ReportsService
{
    public function run(User $user, string $report, array $filters): array
    {
        $this->authorizeReport($user, $report);
        $filters['to_exclusive'] = CarbonImmutable::parse($filters['to'])
            ->addDay()
            ->toDateString();
        $pageSize = $filters['per_page'] ?? 20;

        $result = match ($report) {
            'inventory' => $this->inventory($filters, $pageSize),
            'production' => $this->production($filters, $pageSize),
            'sales' => $this->sales($filters, $pageSize),
            'purchases' => $this->purchases($filters, $pageSize),
            'customers' => $this->customers($filters, $pageSize),
            'suppliers' => $this->suppliers($filters, $pageSize),
            'employees' => $this->employees($filters, $pageSize),
            'financial' => $this->financial($filters, $pageSize),
            default => abort(404, 'The requested report does not exist.'),
        };

        return [
            'report' => $report,
            'from' => $filters['from'],
            'to' => $filters['to'],
            ...$result,
        ];
    }

    private function inventory(array $filters, int $pageSize): array
    {
        $movements = $this->dateRange(
            StockTransaction::query()->with('item:id,name,sku'),
            'created_at',
            $filters,
        )->latest('created_at');
        $page = $movements->paginate($pageSize)->withQueryString();

        return [
            'summary' => [
                'items' => InventoryItem::query()->count(),
                'low_stock_items' => InventoryItem::query()
                    ->whereColumn('quantity_on_hand', '<=', 'reorder_level')
                    ->count(),
                'net_weight_on_hand_g' => $this->decimalValue(
                    'SELECT CAST(COALESCE(SUM(net_weight_on_hand_g), 0) AS DECIMAL(16, 3)) AS value FROM inventory_items WHERE deleted_at IS NULL',
                    3,
                ),
                'movement_count' => (clone $movements)->count(),
            ],
            'rows' => $this->rows($page, fn (StockTransaction $transaction): array => [
                'date' => $transaction->created_at?->toDateTimeString(),
                'item_name' => $transaction->item?->name ?? 'Archived item',
                'sku' => $transaction->item?->sku,
                'type' => $transaction->type,
                'quantity_delta' => $transaction->quantity_delta,
                'net_weight_delta_g' => $transaction->net_weight_delta_g,
                'reference_code' => $transaction->reference_code,
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function production(array $filters, int $pageSize): array
    {
        $query = ProductionJob::query()
            ->where(function (Builder $query) use ($filters): void {
                $this->dateRange($query, 'created_at', $filters);
                $query->orWhere(function (Builder $query) use ($filters): void {
                    $this->dateRange($query, 'completed_at', $filters);
                });
            });
        $summary = (clone $query)
            ->selectRaw('status, COUNT(*) AS jobs, CAST(COALESCE(SUM(actual_net_weight_g), 0) AS DECIMAL(16, 3)) AS finished_weight_g')
            ->groupBy('status')
            ->get()
            ->mapWithKeys(fn ($row): array => [$row->status => [
                'jobs' => (int) $row->jobs,
                'finished_weight_g' => $this->formatDecimal($row->finished_weight_g, 3),
            ]])
            ->all();
        $page = $query->with('finishedItem:id,name,sku')
            ->orderByDesc('created_at')
            ->paginate($pageSize)
            ->withQueryString();

        return [
            'summary' => ['by_status' => $summary],
            'rows' => $this->rows($page, fn (ProductionJob $job): array => [
                'job_number' => $job->job_number,
                'product_name' => $job->product_name,
                'status' => $job->status,
                'target_quantity' => $job->target_quantity,
                'target_net_weight_g' => $job->target_net_weight_g,
                'actual_quantity' => $job->actual_quantity,
                'actual_net_weight_g' => $job->actual_net_weight_g,
                'wastage_weight_g' => $job->wastage_weight_g,
                'created_at' => $job->created_at?->toDateString(),
                'completed_at' => $job->completed_at?->toDateString(),
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function sales(array $filters, int $pageSize): array
    {
        $query = $this->dateRange(
            SalesBill::query()
                ->with('customer:id,name')
                ->select('sales_bills.*')
                ->selectRaw('CAST(total_amount - paid_amount AS DECIMAL(14, 2)) AS balance_due')
                ->where('status', '<>', 'void'),
            'billed_at',
            $filters,
        );
        $page = (clone $query)
            ->orderByDesc('billed_at')
            ->paginate($pageSize)
            ->withQueryString();
        $totals = $this->dateRange(
            SalesBill::query()->where('status', '<>', 'void'),
            'billed_at',
            $filters,
        )->selectRaw(
            'COUNT(*) AS bills, CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, '
                .'CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS paid_amount, '
                .'CAST(COALESCE(SUM(total_amount - paid_amount), 0) AS DECIMAL(14, 2)) AS balance_due',
            )->first();

        return [
            'summary' => [
                'bills' => (int) $totals->bills,
                'total_amount' => (string) $totals->total_amount,
                'paid_amount' => (string) $totals->paid_amount,
                'balance_due' => (string) $totals->balance_due,
            ],
            'rows' => $this->rows($page, fn (SalesBill $bill): array => [
                'bill_number' => $bill->bill_number,
                'customer' => $bill->customer?->name ?? 'Archived customer',
                'billed_at' => $bill->billed_at?->toDateString(),
                'status' => $bill->status,
                'total_amount' => $bill->total_amount,
                'paid_amount' => $bill->paid_amount,
                'balance_due' => $bill->balance_due,
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function purchases(array $filters, int $pageSize): array
    {
        $query = $this->dateRange(
            PurchaseOrder::query()
                ->with('supplier:id,name')
                ->select('purchase_orders.*')
                ->selectRaw('CAST(total_amount - paid_amount AS DECIMAL(14, 2)) AS balance_due')
                ->where('order_status', 'received')
                ->where('status', '<>', 'void'),
            'purchased_at',
            $filters,
        );
        $page = (clone $query)
            ->orderByDesc('purchased_at')
            ->paginate($pageSize)
            ->withQueryString();
        $totals = $this->dateRange(
            PurchaseOrder::query()->where('order_status', 'received')->where('status', '<>', 'void'),
            'purchased_at',
            $filters,
        )->selectRaw(
            'COUNT(*) AS purchases, CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, '
                .'CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS paid_amount, '
                .'CAST(COALESCE(SUM(total_amount - paid_amount), 0) AS DECIMAL(14, 2)) AS balance_due',
            )->first();

        return [
            'summary' => [
                'purchases' => (int) $totals->purchases,
                'total_amount' => (string) $totals->total_amount,
                'paid_amount' => (string) $totals->paid_amount,
                'balance_due' => (string) $totals->balance_due,
            ],
            'rows' => $this->rows($page, fn (PurchaseOrder $purchase): array => [
                'purchase_number' => $purchase->purchase_number,
                'supplier' => $purchase->supplier?->name ?? 'Archived supplier',
                'purchased_at' => $purchase->purchased_at?->toDateString(),
                'order_status' => $purchase->order_status,
                'status' => $purchase->status,
                'total_amount' => $purchase->total_amount,
                'paid_amount' => $purchase->paid_amount,
                'balance_due' => $purchase->balance_due,
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function customers(array $filters, int $pageSize): array
    {
        $query = $this->dateRange(
            DB::table('sales_bills')
                ->join('customers', 'customers.id', '=', 'sales_bills.customer_id')
                ->whereNull('sales_bills.deleted_at')
                ->where('sales_bills.status', '<>', 'void'),
            'sales_bills.billed_at',
            $filters,
        )->groupBy('customers.id', 'customers.name')
            ->selectRaw(
                'customers.id, customers.name, COUNT(sales_bills.id) AS bills, '
                .'CAST(COALESCE(SUM(sales_bills.total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, '
                .'CAST(COALESCE(SUM(sales_bills.paid_amount), 0) AS DECIMAL(14, 2)) AS paid_amount, '
                .'CAST(COALESCE(SUM(sales_bills.total_amount - sales_bills.paid_amount), 0) AS DECIMAL(14, 2)) AS balance_due',
            );
        $page = $query->orderBy('customers.name')->paginate($pageSize)->withQueryString();

        return [
            'summary' => [
                'customers_with_sales' => (int) $this->dateRange(
                    DB::table('sales_bills')
                        ->whereNull('deleted_at')
                        ->where('status', '<>', 'void'),
                    'billed_at',
                    $filters,
                )->distinct()->count('customer_id'),
            ],
            'rows' => $this->rows($page, fn ($row): array => [
                'customer' => $row->name,
                'bills' => (int) $row->bills,
                'total_amount' => $this->formatDecimal($row->total_amount),
                'paid_amount' => $this->formatDecimal($row->paid_amount),
                'balance_due' => $this->formatDecimal($row->balance_due),
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function suppliers(array $filters, int $pageSize): array
    {
        $query = $this->dateRange(
            DB::table('purchase_orders')
                ->join('suppliers', 'suppliers.id', '=', 'purchase_orders.supplier_id')
                ->whereNull('purchase_orders.deleted_at')
                ->where('purchase_orders.order_status', 'received')
                ->where('purchase_orders.status', '<>', 'void'),
            'purchase_orders.purchased_at',
            $filters,
        )->groupBy('suppliers.id', 'suppliers.name')
            ->selectRaw(
                'suppliers.id, suppliers.name, COUNT(purchase_orders.id) AS purchases, '
                .'CAST(COALESCE(SUM(purchase_orders.total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, '
                .'CAST(COALESCE(SUM(purchase_orders.paid_amount), 0) AS DECIMAL(14, 2)) AS paid_amount, '
                .'CAST(COALESCE(SUM(purchase_orders.total_amount - purchase_orders.paid_amount), 0) AS DECIMAL(14, 2)) AS balance_due',
            );
        $page = $query->orderBy('suppliers.name')->paginate($pageSize)->withQueryString();

        return [
            'summary' => [
                'suppliers_with_purchases' => (int) $this->dateRange(
                    DB::table('purchase_orders')
                        ->whereNull('deleted_at')
                        ->where('order_status', 'received')
                        ->where('status', '<>', 'void'),
                    'purchased_at',
                    $filters,
                )->distinct()->count('supplier_id'),
            ],
            'rows' => $this->rows($page, fn ($row): array => [
                'supplier' => $row->name,
                'purchases' => (int) $row->purchases,
                'total_amount' => $this->formatDecimal($row->total_amount),
                'paid_amount' => $this->formatDecimal($row->paid_amount),
                'balance_due' => $this->formatDecimal($row->balance_due),
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function employees(array $filters, int $pageSize): array
    {
        $query = $this->dateRange(
            AttendanceRecord::query()
                ->join('employees', 'employees.id', '=', 'attendance_records.employee_id')
                ->whereNull('employees.deleted_at'),
            'attendance_records.attendance_date',
            $filters,
        )->groupBy('employees.id', 'employees.employee_code', 'employees.name', 'employees.department')
            ->selectRaw(
                'employees.id, employees.employee_code, employees.name, employees.department, '
                .'COUNT(attendance_records.id) AS records, '
                .'SUM(CASE WHEN attendance_records.status = \'present\' THEN 1 ELSE 0 END) AS present_days, '
                .'SUM(CASE WHEN attendance_records.status = \'late\' THEN 1 ELSE 0 END) AS late_days, '
                .'SUM(CASE WHEN attendance_records.status = \'absent\' THEN 1 ELSE 0 END) AS absent_days, '
                .'SUM(CASE WHEN attendance_records.status = \'half_day\' THEN 1 ELSE 0 END) AS half_days, '
                .'SUM(CASE WHEN attendance_records.status = \'leave\' THEN 1 ELSE 0 END) AS leave_days',
            );
        $page = $query->orderBy('employees.name')->paginate($pageSize)->withQueryString();

        return [
            'summary' => [
                'employees_with_attendance' => (int) $this->dateRange(
                    DB::table('attendance_records'),
                    'attendance_date',
                    $filters,
                )->distinct()->count('employee_id'),
                'attendance_records' => (int) $this->dateRange(
                    DB::table('attendance_records'),
                    'attendance_date',
                    $filters,
                )->count(),
            ],
            'rows' => $this->rows($page, fn ($row): array => [
                'employee_code' => $row->employee_code,
                'employee' => $row->name,
                'department' => $row->department,
                'records' => (int) $row->records,
                'present_days' => (int) $row->present_days,
                'late_days' => (int) $row->late_days,
                'absent_days' => (int) $row->absent_days,
                'half_days' => (int) $row->half_days,
                'leave_days' => (int) $row->leave_days,
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function financial(array $filters, int $pageSize): array
    {
        $sales = $this->dateRange(
            SalesBill::query()->where('status', '<>', 'void'),
            'billed_at',
            $filters,
        );
        $purchases = $this->dateRange(
            PurchaseOrder::query()->where('status', '<>', 'void'),
            'purchased_at',
            $filters,
        );
        $income = (clone $sales)->selectRaw(
            'CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total, '
            .'CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS settled',
        )->first();
        $outgoing = (clone $purchases)->selectRaw(
            'CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total, '
            .'CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS settled',
        )->first();
        $expensesQuery = $this->dateRange(
            Expense::query(),
            'expense_date',
            $filters,
        );
        $expenseTotal = (clone $expensesQuery)
            ->selectRaw('CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS total')
            ->value('total');
        $customerPayments = DB::table('customer_payments')
            ->whereDate('received_at', '>=', $filters['from'])
            ->whereDate('received_at', '<=', $filters['to']);
        $supplierPayments = DB::table('supplier_payments')
            ->whereDate('paid_at', '>=', $filters['from'])
            ->whereDate('paid_at', '<=', $filters['to']);
        $customerPaymentTotal = (clone $customerPayments)
            ->selectRaw('CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS total')
            ->value('total');
        $supplierPaymentTotal = (clone $supplierPayments)
            ->selectRaw('CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS total')
            ->value('total');
        $salesRows = $this->dateRange(
            DB::table('sales_bills')
                ->whereNull('deleted_at')
                ->where('status', '<>', 'void'),
            'billed_at',
            $filters,
        )->selectRaw("'sales' AS category, CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS settled_amount");
        $purchaseRows = $this->dateRange(
            DB::table('purchase_orders')
                ->whereNull('deleted_at')
                ->where('order_status', 'received')
                ->where('status', '<>', 'void'),
            'purchased_at',
            $filters,
        )->selectRaw("'purchases' AS category, CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS settled_amount");
        $expenseRows = $this->dateRange(
            DB::table('expenses')->whereNull('deleted_at'),
            'expense_date',
            $filters,
        )->selectRaw("'expenses' AS category, CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS total_amount, CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS settled_amount");

        $customerPaymentRows = DB::table('customer_payments')
            ->whereDate('received_at', '>=', $filters['from'])
            ->whereDate('received_at', '<=', $filters['to'])
            ->selectRaw("'customer_payments' AS category, CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS total_amount, CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS settled_amount");
        $supplierPaymentRows = DB::table('supplier_payments')
            ->whereDate('paid_at', '>=', $filters['from'])
            ->whereDate('paid_at', '<=', $filters['to'])
            ->selectRaw("'supplier_payments' AS category, CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS total_amount, CAST(COALESCE(SUM(amount), 0) AS DECIMAL(14, 2)) AS settled_amount");

        $rows = DB::query()
            ->fromSub($salesRows, 'financial_rows')
            ->unionAll($purchaseRows)
            ->unionAll($expenseRows)
            ->unionAll($customerPaymentRows)
            ->unionAll($supplierPaymentRows);
        $page = $rows->orderBy('category')->paginate($pageSize)->withQueryString();

        return [
            'summary' => [
                'sales_amount' => $this->formatDecimal($income->total),
                'sales_paid_on_bills' => $this->formatDecimal($income->settled),
                'purchase_amount' => $this->formatDecimal($outgoing->total),
                'purchase_paid_on_orders' => $this->formatDecimal($outgoing->settled),
                'customer_payments_received' => $this->formatDecimal($customerPaymentTotal),
                'supplier_payments_made' => $this->formatDecimal($supplierPaymentTotal),
                'expenses' => $this->formatDecimal($expenseTotal),
            ],
            'rows' => $this->rows($page, fn ($row): array => [
                'category' => $row->category,
                'total_amount' => $this->formatDecimal($row->total_amount),
                'settled_amount' => $this->formatDecimal($row->settled_amount),
            ]),
            'pagination' => $this->pagination($page),
        ];
    }

    private function authorizeReport(User $user, string $report): void
    {
        abort_unless($user->hasPermissionTo('reports.view'), 403);
        $required = match ($report) {
            'inventory' => ['inventory.view'],
            'production' => ['production.view'],
            'sales' => ['bills.view'],
            'purchases' => ['purchases.view'],
            'customers' => ['customers.view', 'bills.view'],
            'suppliers' => ['suppliers.view', 'purchases.view'],
            'employees' => ['employees.view'],
            'financial' => ['finance.view'],
            default => abort(404, 'The requested report does not exist.'),
        };
        foreach ($required as $permission) {
            abort_unless($user->hasPermissionTo($permission), 403);
        }
    }

    private function rows($paginator, callable $map): array
    {
        return $paginator->getCollection()->map($map)->values()->all();
    }

    private function dateRange(
        Builder|QueryBuilder $query,
        string $column,
        array $filters,
    ): Builder|QueryBuilder {
        return $query
            ->where($column, '>=', $filters['from'])
            ->where($column, '<', $filters['to_exclusive']);
    }

    private function pagination($paginator): array
    {
        return [
            'current_page' => $paginator->currentPage(),
            'last_page' => $paginator->lastPage(),
            'per_page' => $paginator->perPage(),
            'total' => $paginator->total(),
        ];
    }

    private function decimalValue(string $query, int $scale = 2): string
    {
        return $this->formatDecimal(DB::selectOne($query)->value, $scale);
    }

    private function formatDecimal(mixed $value, int $scale = 2): string
    {
        $text = trim((string) ($value ?? '0'));
        $negative = str_starts_with($text, '-');
        $text = ltrim($text, '+-');
        [$whole, $fraction] = array_pad(explode('.', $text, 2), 2, '');
        $fraction = substr(str_pad($fraction, $scale, '0'), 0, $scale);

        return ($negative ? '-' : '').$whole.'.'.$fraction;
    }
}
