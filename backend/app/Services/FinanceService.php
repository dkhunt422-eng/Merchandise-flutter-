<?php

namespace App\Services;

use App\Models\Expense;
use App\Models\User;
use App\Support\FixedDecimal;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class FinanceService
{
    public function summary(): array
    {
        $monthStart = now()->startOfMonth();
        $monthEnd = now()->endOfMonth();
        $monthStartDate = $monthStart->toDateString();
        $monthEndExclusive = $monthEnd->copy()->addDay()->toDateString();

        return [
            'receivables' => $this->sum(
                DB::table('sales_bills')->whereNull('deleted_at')->whereIn('status', ['issued', 'partial']),
                'total_amount - paid_amount',
            ),
            'payables' => $this->sum(
                DB::table('purchase_orders')->whereNull('deleted_at')
                    ->where('order_status', 'received')->whereIn('status', ['received', 'partial']),
                'total_amount - paid_amount',
            ),
            'sales_this_month' => $this->sum(
                DB::table('sales_bills')
                    ->whereNull('deleted_at')
                    ->where('billed_at', '>=', $monthStartDate)
                    ->where('billed_at', '<', $monthEndExclusive)
                    ->where('status', '<>', 'void'),
                'total_amount',
            ),
            'purchases_this_month' => $this->sum(
                DB::table('purchase_orders')
                    ->whereNull('deleted_at')
                    ->where('purchased_at', '>=', $monthStartDate)
                    ->where('purchased_at', '<', $monthEndExclusive)
                    ->where('order_status', 'received')
                    ->where('status', '<>', 'void'),
                'total_amount',
            ),
            'customer_payments_this_month' => $this->sum(
                DB::table('customer_payments')->whereBetween('received_at', [$monthStart, $monthEnd]),
                'amount',
            ),
            'supplier_payments_this_month' => $this->sum(
                DB::table('supplier_payments')->whereBetween('paid_at', [$monthStart, $monthEnd]),
                'amount',
            ),
            'expenses_this_month' => $this->sum(
                DB::table('expenses')
                    ->whereNull('deleted_at')
                    ->where('expense_date', '>=', $monthStartDate)
                    ->where('expense_date', '<', $monthEndExclusive),
                'amount',
            ),
        ];
    }

    public function transactions(User $user, array $filters): LengthAwarePaginator
    {
        $sources = [];

        if ($user->hasPermissionTo('bills.view')) {
            $sources[] = DB::table('customer_payments')
                ->join('sales_bills', 'sales_bills.id', '=', 'customer_payments.sales_bill_id')
                ->join('customers', 'customers.id', '=', 'sales_bills.customer_id')
                ->whereNull('sales_bills.deleted_at')
                ->where('sales_bills.status', '<>', 'void')
                ->selectRaw(
                    "'customer_payment' AS source_type, customer_payments.id AS source_id, 'income' AS direction, customer_payments.received_at AS occurred_at, CAST(customer_payments.amount AS DECIMAL(14, 2)) AS amount, customer_payments.payment_method AS payment_method, customer_payments.reference AS reference, COALESCE(customer_payments.notes, '') AS description, customers.name AS party_name, NULL AS category",
                );
        }

        if ($user->hasPermissionTo('purchases.view')) {
            $sources[] = DB::table('supplier_payments')
                ->join('purchase_orders', 'purchase_orders.id', '=', 'supplier_payments.purchase_order_id')
                ->join('suppliers', 'suppliers.id', '=', 'purchase_orders.supplier_id')
                ->whereNull('purchase_orders.deleted_at')
                ->where('purchase_orders.order_status', 'received')
                ->where('purchase_orders.status', '<>', 'void')
                ->selectRaw(
                    "'supplier_payment' AS source_type, supplier_payments.id AS source_id, 'outflow' AS direction, supplier_payments.paid_at AS occurred_at, CAST(supplier_payments.amount AS DECIMAL(14, 2)) AS amount, supplier_payments.payment_method AS payment_method, supplier_payments.reference AS reference, COALESCE(supplier_payments.notes, '') AS description, suppliers.name AS party_name, NULL AS category",
                );
        }

        if ($user->hasPermissionTo('expenses.view')) {
            $sources[] = DB::table('expenses')
                ->whereNull('expenses.deleted_at')
                ->selectRaw(
                    "'expense' AS source_type, expenses.id AS source_id, 'outflow' AS direction, expenses.expense_date AS occurred_at, CAST(expenses.amount AS DECIMAL(14, 2)) AS amount, expenses.payment_method AS payment_method, expenses.reference AS reference, expenses.description AS description, NULL AS party_name, expenses.category AS category",
                );
        }

        $perPage = (int) ($filters['per_page'] ?? 20);
        $pageNumber = (int) ($filters['page'] ?? 1);
        if ($sources === []) {
            return new LengthAwarePaginator(
                [],
                0,
                $perPage,
                $pageNumber,
                ['path' => LengthAwarePaginator::resolveCurrentPath()],
            );
        }

        $combined = array_shift($sources);
        foreach ($sources as $source) {
            $combined->unionAll($source);
        }

        $query = DB::query()->fromSub($combined, 'finance_transactions');
        if (! empty($filters['q'])) {
            $term = '%'.str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], trim($filters['q'])).'%';
            $query->where(function ($query) use ($term): void {
                $query->where('description', 'like', $term)
                    ->orWhere('party_name', 'like', $term)
                    ->orWhere('category', 'like', $term)
                    ->orWhere('reference', 'like', $term)
                    ->orWhere('source_type', 'like', $term);
            });
        }
        if (isset($filters['direction'])) {
            $query->where('direction', $filters['direction']);
        }
        if (isset($filters['from'])) {
            $query->whereDate('occurred_at', '>=', $filters['from']);
        }
        if (isset($filters['to'])) {
            $query->whereDate('occurred_at', '<=', $filters['to']);
        }

        return $query
            ->orderByDesc('occurred_at')
            ->orderByDesc('source_type')
            ->orderByDesc('source_id')
            ->paginate($perPage, ['*'], 'page', $pageNumber)
            ->withQueryString();
    }

    public function createExpense(User $actor, array $attributes): Expense
    {
        return Expense::query()->create([...$attributes, 'created_by' => $actor->getKey()]);
    }

    public function updateExpense(Expense $expense, array $attributes): Expense
    {
        $expense->update($attributes);

        return $expense->refresh();
    }

    public function archiveExpense(Expense $expense): void
    {
        $expense->delete();
    }

    private function sum($query, string $expression): string
    {
        $value = (string) $query
            ->selectRaw("CAST(COALESCE(SUM({$expression}), 0) AS DECIMAL(16, 2)) AS total")
            ->value('total');

        return FixedDecimal::format($value, 2);
    }
}
