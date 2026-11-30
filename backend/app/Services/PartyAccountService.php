<?php

namespace App\Services;

use App\Models\Customer;
use App\Models\PurchaseOrder;
use App\Models\SalesBill;
use App\Models\SalesOrder;
use App\Models\Supplier;
use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Support\Facades\DB;

class PartyAccountService
{
    public function customerAccount(Customer $customer, User $user): array
    {
        $account = [];
        if ($user->hasPermissionTo('bills.view')) {
            $totals = DB::table('sales_bills')
                ->whereNull('deleted_at')
                ->where('customer_id', $customer->getKey())
                ->where('status', '<>', 'void')
                ->selectRaw(
                    'COUNT(*) AS bills, '
                    .'CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, '
                    .'CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS paid_amount, '
                    .'CAST(COALESCE(SUM(total_amount - paid_amount), 0) AS DECIMAL(14, 2)) AS balance_due',
                )->first();
            $payments = DB::table('customer_payments')
                ->join('sales_bills', 'sales_bills.id', '=', 'customer_payments.sales_bill_id')
                ->where('sales_bills.customer_id', $customer->getKey())
                ->whereNull('sales_bills.deleted_at')
                ->selectRaw(
                    'COUNT(customer_payments.id) AS payments, '
                    .'CAST(COALESCE(SUM(customer_payments.amount), 0) AS DECIMAL(14, 2)) AS total_amount',
                )->first();
            $account['billing'] = [
                'bill_count' => (int) $totals->bills,
                'total_amount' => $this->formatDecimal($totals->total_amount),
                'paid_amount' => $this->formatDecimal($totals->paid_amount),
                'outstanding_balance' => $this->formatDecimal($totals->balance_due),
                'payment_count' => (int) $payments->payments,
                'payment_total' => $this->formatDecimal($payments->total_amount),
            ];
        }

        if ($user->hasPermissionTo('sales_orders.view')) {
            $statuses = SalesOrder::query()
                ->where('customer_id', $customer->getKey())
                ->selectRaw('status, COUNT(*) AS orders')
                ->groupBy('status')
                ->get()
                ->mapWithKeys(fn ($row): array => [$row->status => (int) $row->orders])
                ->all();
            $account['orders'] = [
                'order_count' => array_sum($statuses),
                'by_status' => $statuses,
            ];
        }

        return $account;
    }

    public function supplierAccount(Supplier $supplier, User $user): array
    {
        if (! $user->hasPermissionTo('purchases.view')) {
            return [];
        }

        $totals = DB::table('purchase_orders')
            ->whereNull('deleted_at')
            ->where('supplier_id', $supplier->getKey())
            ->where('order_status', 'received')
            ->where('status', '<>', 'void')
            ->selectRaw(
                'COUNT(*) AS purchases, '
                .'CAST(COALESCE(SUM(total_amount), 0) AS DECIMAL(14, 2)) AS total_amount, '
                .'CAST(COALESCE(SUM(paid_amount), 0) AS DECIMAL(14, 2)) AS paid_amount, '
                .'CAST(COALESCE(SUM(total_amount - paid_amount), 0) AS DECIMAL(14, 2)) AS balance_due',
            )->first();
        $payments = DB::table('supplier_payments')
            ->join('purchase_orders', 'purchase_orders.id', '=', 'supplier_payments.purchase_order_id')
            ->where('purchase_orders.supplier_id', $supplier->getKey())
            ->whereNull('purchase_orders.deleted_at')
            ->where('purchase_orders.order_status', 'received')
            ->selectRaw(
                'COUNT(supplier_payments.id) AS payments, '
                .'CAST(COALESCE(SUM(supplier_payments.amount), 0) AS DECIMAL(14, 2)) AS total_amount',
            )->first();

        return [
            'purchase_count' => (int) $totals->purchases,
            'total_amount' => $this->formatDecimal($totals->total_amount),
            'paid_amount' => $this->formatDecimal($totals->paid_amount),
            'outstanding_balance' => $this->formatDecimal($totals->balance_due),
            'payment_count' => (int) $payments->payments,
            'payment_total' => $this->formatDecimal($payments->total_amount),
        ];
    }

    public function customerHistory(Customer $customer, string $type, int $pageSize): array
    {
        $query = match ($type) {
            'orders' => SalesOrder::query()
                ->where('customer_id', $customer->getKey())
                ->select(['id', 'order_number', 'order_date', 'due_date', 'total_amount', 'status', 'sales_bill_id'])
                ->orderByDesc('order_date')
                ->orderByDesc('id'),
            'bills' => SalesBill::query()
                ->where('customer_id', $customer->getKey())
                ->select(['id', 'bill_number', 'billed_at', 'due_date', 'total_amount', 'paid_amount', 'status'])
                ->selectRaw('CAST(CASE WHEN status = \'void\' THEN 0 ELSE total_amount - paid_amount END AS DECIMAL(14, 2)) AS balance_due')
                ->orderByDesc('billed_at')
                ->orderByDesc('id'),
            'payments' => DB::table('customer_payments')
                ->join('sales_bills', 'sales_bills.id', '=', 'customer_payments.sales_bill_id')
                ->where('sales_bills.customer_id', $customer->getKey())
                ->whereNull('sales_bills.deleted_at')
                ->select([
                    'customer_payments.id', 'customer_payments.amount',
                    'customer_payments.payment_method', 'customer_payments.reference',
                    'customer_payments.received_at', 'sales_bills.bill_number',
                ])
                ->orderByDesc('customer_payments.received_at')
                ->orderByDesc('customer_payments.id'),
            default => abort(404),
        };

        return $this->paginated($query->paginate($pageSize));
    }

    public function supplierHistory(Supplier $supplier, string $type, int $pageSize): array
    {
        $query = match ($type) {
            'purchases' => PurchaseOrder::query()
                ->where('supplier_id', $supplier->getKey())
                ->select(['id', 'purchase_number', 'purchased_at', 'due_date', 'total_amount', 'paid_amount', 'status', 'order_status'])
                ->selectRaw("CAST(CASE WHEN order_status = 'received' AND status <> 'void' THEN total_amount - paid_amount ELSE 0 END AS DECIMAL(14, 2)) AS balance_due")
                ->orderByDesc('purchased_at')
                ->orderByDesc('id'),
            'payments' => DB::table('supplier_payments')
                ->join('purchase_orders', 'purchase_orders.id', '=', 'supplier_payments.purchase_order_id')
                ->where('purchase_orders.supplier_id', $supplier->getKey())
                ->whereNull('purchase_orders.deleted_at')
                ->select([
                    'supplier_payments.id', 'supplier_payments.amount',
                    'supplier_payments.payment_method', 'supplier_payments.reference',
                    'supplier_payments.paid_at', 'purchase_orders.purchase_number',
                ])
                ->orderByDesc('supplier_payments.paid_at')
                ->orderByDesc('supplier_payments.id'),
            default => abort(404),
        };

        return $this->paginated($query->paginate($pageSize));
    }

    private function paginated(LengthAwarePaginator $paginator): array
    {
        return [
            'data' => $paginator->getCollection()->map(
                fn ($row): array => $this->formatRow(
                    $row instanceof Model ? $row->toArray() : (array) $row,
                ),
            )->values()->all(),
            'meta' => [
                'current_page' => $paginator->currentPage(),
                'last_page' => $paginator->lastPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
            ],
        ];
    }

    private function formatRow(array $row): array
    {
        foreach (['amount', 'total_amount', 'paid_amount', 'balance_due'] as $field) {
            if (array_key_exists($field, $row) && $row[$field] !== null) {
                $row[$field] = $this->formatDecimal($row[$field]);
            }
        }

        return $row;
    }

    private function formatDecimal(mixed $value): string
    {
        $text = trim((string) ($value ?? '0'));
        $negative = str_starts_with($text, '-');
        $text = ltrim($text, '+-');
        [$whole, $fraction] = array_pad(explode('.', $text, 2), 2, '');
        $fraction = substr(str_pad($fraction, 2, '0'), 0, 2);

        return ($negative ? '-' : '').$whole.'.'.$fraction;
    }
}
