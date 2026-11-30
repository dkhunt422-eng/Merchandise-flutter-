<?php

namespace App\Services;

use App\Support\FixedDecimal;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use App\Models\Customer;
use App\Models\CustomerPayment;
use App\Models\InventoryItem;
use App\Models\SalesBill;
use App\Models\SalesBillItem;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class BillingService
{
    public function __construct(private readonly InventoryService $inventory)
    {
    }

    public function create(User $actor, array $attributes): SalesBill
    {
        return DB::transaction(function () use ($actor, $attributes): SalesBill {
            $items = $attributes['items'];
            unset($attributes['items']);

            Customer::query()->lockForUpdate()->findOrFail($attributes['customer_id']);
            $bill = SalesBill::query()->create([
                ...$attributes,
                'subtotal' => '0.00',
                'discount_amount' => (string) ($attributes['discount_amount'] ?? '0.00'),
                'tax_percent' => (string) ($attributes['tax_percent'] ?? '0.000'),
                'tax_amount' => '0.00',
                'total_amount' => '0.00',
                'paid_amount' => '0.00',
                'status' => 'issued',
                'created_by' => $actor->getKey(),
            ]);

            $this->addItems($bill, $items, $actor);
            $this->recalculate($bill);

            return $this->loadBill($bill);
        });
    }

    public function update(SalesBill $bill, User $actor, array $attributes): SalesBill
    {
        return DB::transaction(function () use ($bill, $actor, $attributes): SalesBill {
            $locked = SalesBill::query()->lockForUpdate()->findOrFail($bill->getKey());
            if ($locked->status !== 'issued' || ! $this->isZero($locked->paid_amount)) {
                abort(409, 'Only an unpaid bill can be edited.');
            }
            if ($locked->payments()->exists()) {
                abort(409, 'A bill with payment history cannot be edited.');
            }

            $items = $attributes['items'];
            unset($attributes['items']);
            Customer::query()->lockForUpdate()->findOrFail($attributes['customer_id']);
            $this->returnItems($locked, $actor, 'Stock returned before bill edit.');
            $locked->items()->delete();
            $locked->update([
                ...$attributes,
                'discount_amount' => (string) ($attributes['discount_amount'] ?? '0.00'),
                'tax_percent' => (string) ($attributes['tax_percent'] ?? '0.000'),
            ]);

            $this->addItems($locked, $items, $actor);
            $this->recalculate($locked);

            return $this->loadBill($locked);
        });
    }

    public function void(SalesBill $bill, User $actor): SalesBill
    {
        return DB::transaction(function () use ($bill, $actor): SalesBill {
            $locked = SalesBill::query()->lockForUpdate()->findOrFail($bill->getKey());
            if ($locked->status !== 'issued' || ! $this->isZero($locked->paid_amount)
                || $locked->payments()->exists()) {
                abort(409, 'A bill can only be voided before any payment is recorded.');
            }

            $this->returnItems($locked, $actor, 'Sales bill voided.');
            $locked->status = 'void';
            $locked->save();

            return $this->loadBill($locked);
        });
    }

    public function receivePayment(SalesBill $bill, User $actor, array $attributes): SalesBill
    {
        return DB::transaction(function () use ($bill, $actor, $attributes): SalesBill {
            $locked = SalesBill::query()->lockForUpdate()->findOrFail($bill->getKey());
            if ($locked->status === 'void') {
                abort(409, 'A void bill cannot receive payments.');
            }

            $amount = (string) $attributes['amount'];
            $balance = $this->subtract($locked->total_amount, $locked->paid_amount, 14, 2);
            if (! $this->lessThanOrEqual($amount, $balance, 14, 2)) {
                throw ValidationException::withMessages([
                    'amount' => ['Payment cannot exceed the outstanding balance.'],
                ]);
            }

            CustomerPayment::query()->create([
                ...$attributes,
                'sales_bill_id' => $locked->getKey(),
                'received_by' => $actor->getKey(),
                'received_at' => $attributes['received_at'] ?? now(),
            ]);
            $newPaid = $this->add($locked->paid_amount, $amount, 14, 2);
            $locked->paid_amount = $newPaid;
            $locked->status = $this->lessThanOrEqual($locked->total_amount, $newPaid, 14, 2)
                ? 'paid'
                : 'partial';
            $locked->save();

            return $this->loadBill($locked, includePayments: true);
        });
    }

    public function loadBill(SalesBill $bill, bool $includePayments = true): SalesBill
    {
        $query = SalesBill::query()
            ->select('sales_bills.*')
            ->selectRaw('CAST(total_amount - paid_amount AS DECIMAL(14, 2)) AS balance_due')
            ->with(['customer', 'items.inventoryItem']);
        if ($includePayments) {
            $query->with(['payments.receiver']);
        }

        return $query->findOrFail($bill->getKey());
    }

    private function addItems(SalesBill $bill, array $items, User $actor): void
    {
        foreach ($items as $attributes) {
            $item = InventoryItem::query()->lockForUpdate()->findOrFail($attributes['inventory_item_id']);
            $quantity = (string) $attributes['quantity'];
            $grossWeight = isset($attributes['gross_weight_g'])
                ? (string) $attributes['gross_weight_g']
                : null;
            $netWeight = (string) $attributes['net_weight_g'];
            if ($this->isZero($quantity) && $this->isZero($netWeight)) {
                throw ValidationException::withMessages([
                    'items' => ['Each bill line must use a non-zero quantity or net weight.'],
                ]);
            }

            $rate = (string) $attributes['unit_rate'];
            $makingCharge = (string) ($attributes['making_charge'] ?? $item->making_charge ?? '0.00');
            $lineTotal = $this->calculateLineTotal($netWeight, $rate, $quantity, $makingCharge);
            $bill->items()->create([
                'inventory_item_id' => $item->getKey(),
                'item_name' => $item->name,
                'sku' => $item->sku,
                'quantity' => $quantity,
                'gross_weight_g' => $grossWeight,
                'net_weight_g' => $netWeight,
                'unit_rate' => $rate,
                'making_charge' => $makingCharge,
                'line_total' => $lineTotal,
            ]);
            $this->inventory->adjust($item, $actor, [
                'quantity_delta' => $this->negative($quantity),
                'net_weight_delta_g' => $this->negative($netWeight),
                'unit_rate' => $rate,
                'reference_type' => 'sales_bill',
                'reference_id' => $bill->getKey(),
                'reference_code' => $bill->bill_number,
                'notes' => 'Stock issued for sales bill '.$bill->bill_number,
            ], 'sales_issue');
        }
    }

    private function returnItems(SalesBill $bill, User $actor, string $reason): void
    {
        foreach ($bill->items()->with('inventoryItem')->lockForUpdate()->get() as $line) {
            $item = $line->inventoryItem;
            if ($item === null || $item->trashed()) {
                abort(409, 'A bill item is archived and its stock cannot be returned.');
            }
            $this->inventory->adjust($item, $actor, [
                'quantity_delta' => $line->quantity,
                'net_weight_delta_g' => $line->net_weight_g,
                'unit_rate' => $line->unit_rate,
                'reference_type' => 'sales_bill',
                'reference_id' => $bill->getKey(),
                'reference_code' => $bill->bill_number,
                'notes' => $reason,
            ], 'sales_return');
        }
    }

    private function recalculate(SalesBill $bill): void
    {
        $lineTotals = DB::table('sales_bill_items')
            ->where('sales_bill_id', $bill->getKey())
            ->pluck('line_total')
            ->map(fn ($value): string => (string) $value)
            ->all();
        $totals = $this->calculateTotals(
            $lineTotals,
            (string) $bill->discount_amount,
            (string) $bill->tax_percent,
        );

        $bill->update([
            'subtotal' => $totals['subtotal'],
            'tax_amount' => $totals['tax_amount'],
            'total_amount' => $totals['total_amount'],
        ]);
    }

    /** @return array{subtotal: string, discount_amount: string, tax_percent: string, tax_amount: string, total_amount: string} */
    public function calculateTotals(array $lineTotals, string $discount, string $taxPercent): array
    {
        $subtotal = '0.00';
        foreach ($lineTotals as $lineTotal) {
            $subtotal = $this->add($subtotal, (string) $lineTotal, 14, 2);
        }
        if (! $this->lessThanOrEqual($discount, $subtotal, 14, 2)) {
            throw ValidationException::withMessages([
                'discount_amount' => ['Discount cannot exceed the item subtotal.'],
            ]);
        }
        $taxable = $this->subtract($subtotal, $discount, 14, 2);
        $tax = $this->taxAmount($taxable, $taxPercent);
        $total = $this->add($taxable, $tax, 14, 2);
        if ($this->isZero($total)) {
            throw ValidationException::withMessages([
                'items' => ['The document must have a positive total after discounts and tax.'],
            ]);
        }

        return [
            'subtotal' => $subtotal,
            'discount_amount' => $discount,
            'tax_percent' => $taxPercent,
            'tax_amount' => $tax,
            'total_amount' => $total,
        ];
    }

    public function calculateLineTotal(string $weight, string $rate, string $quantity, string $makingCharge): string
    {
        $row = DB::selectOne(
            'SELECT CAST(ROUND(CAST(? AS DECIMAL(16, 3)) * CAST(? AS DECIMAL(14, 2)) '
            .' + CAST(? AS DECIMAL(14, 3)) * CAST(? AS DECIMAL(14, 2)), 2) AS DECIMAL(14, 2)) AS value',
            [$weight, $rate, $quantity, $makingCharge],
        );

        return (string) $row->value;
    }

    private function taxAmount(string $taxable, string $percent): string
    {
        return FixedDecimal::format(
            BigDecimal::of($taxable)
                ->multipliedBy($percent)
                ->dividedBy('100', 2, RoundingMode::HalfUp),
            2,
        );
    }

    private function lessThanOrEqual(string $left, string $right, int $precision, int $scale): bool
    {
        $row = DB::selectOne(
            "SELECT CAST(? AS DECIMAL({$precision}, {$scale})) <= CAST(? AS DECIMAL({$precision}, {$scale})) AS value",
            [$left, $right],
        );

        return (int) $row->value === 1;
    }

    private function subtract(string $left, string $right, int $precision, int $scale): string
    {
        $row = DB::selectOne(
            "SELECT CAST(CAST(? AS DECIMAL({$precision}, {$scale})) - CAST(? AS DECIMAL({$precision}, {$scale})) AS DECIMAL({$precision}, {$scale})) AS value",
            [$left, $right],
        );

        return (string) $row->value;
    }

    private function add(string $left, string $right, int $precision, int $scale): string
    {
        $row = DB::selectOne(
            "SELECT CAST(CAST(? AS DECIMAL({$precision}, {$scale})) + CAST(? AS DECIMAL({$precision}, {$scale})) AS DECIMAL({$precision}, {$scale})) AS value",
            [$left, $right],
        );

        return (string) $row->value;
    }

    private function isZero(string $value): bool
    {
        return preg_match('/^[+-]?0*(?:\.0*)?$/D', trim($value)) === 1;
    }

    private function negative(string $value): string
    {
        $value = trim($value);

        return str_starts_with($value, '-') ? $value : '-'.$value;
    }
}
