<?php

namespace App\Services;

use App\Support\FixedDecimal;
use Brick\Math\BigDecimal;
use Brick\Math\RoundingMode;
use App\Models\InventoryItem;
use App\Models\PurchaseOrder;
use App\Models\Supplier;
use App\Models\SupplierPayment;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class PurchaseService
{
    public function __construct(private readonly InventoryService $inventory)
    {
    }

    public function create(User $actor, array $attributes): PurchaseOrder
    {
        return DB::transaction(function () use ($actor, $attributes): PurchaseOrder {
            $items = $attributes['items'];
            unset($attributes['items']);
            $orderStatus = $attributes['order_status'] ?? 'received';
            unset($attributes['order_status']);
            if ($orderStatus === 'received') {
                abort_unless($actor->hasPermissionTo('purchases.receive'), 403);
            }
            Supplier::query()->lockForUpdate()->findOrFail($attributes['supplier_id']);
            $purchase = PurchaseOrder::query()->create([
                ...$attributes,
                'subtotal' => '0.00',
                'discount_amount' => (string) ($attributes['discount_amount'] ?? '0.00'),
                'tax_percent' => (string) ($attributes['tax_percent'] ?? '0.000'),
                'tax_amount' => '0.00',
                'total_amount' => '0.00',
                'paid_amount' => '0.00',
                'status' => 'received',
                'order_status' => $orderStatus,
                'created_by' => $actor->getKey(),
            ]);
            $this->addItems($purchase, $items);
            $this->recalculate($purchase);
            if ($orderStatus === 'received') {
                $this->receiveItems($purchase, $actor);
            }

            return $this->loadPurchase($purchase);
        });
    }

    public function update(PurchaseOrder $purchase, User $actor, array $attributes): PurchaseOrder
    {
        return DB::transaction(function () use ($purchase, $actor, $attributes): PurchaseOrder {
            $locked = PurchaseOrder::query()->lockForUpdate()->findOrFail($purchase->getKey());
            if (! in_array($locked->order_status, ['draft', 'received'], true)
                || $locked->status !== 'received' || ! $this->isZero($locked->paid_amount)
                || $locked->payments()->exists()) {
                abort(409, 'Only an unpaid draft or received purchase can be edited.');
            }
            $items = $attributes['items'];
            unset($attributes['items']);
            Supplier::query()->lockForUpdate()->findOrFail($attributes['supplier_id']);
            $wasReceived = $locked->order_status === 'received';
            if ($wasReceived) {
                $this->returnItems($locked, $actor, 'Stock reversed before purchase edit.');
            }
            $locked->items()->delete();
            $locked->update([
                ...$attributes,
                'discount_amount' => (string) ($attributes['discount_amount'] ?? '0.00'),
                'tax_percent' => (string) ($attributes['tax_percent'] ?? '0.000'),
            ]);
            $this->addItems($locked, $items);
            $this->recalculate($locked);
            if ($wasReceived) {
                $this->receiveItems($locked, $actor);
            }

            return $this->loadPurchase($locked);
        });
    }

    public function placeOrder(PurchaseOrder $purchase): PurchaseOrder
    {
        return DB::transaction(function () use ($purchase): PurchaseOrder {
            $locked = PurchaseOrder::query()->lockForUpdate()->findOrFail($purchase->getKey());
            if ($locked->order_status !== 'draft') {
                abort(409, 'Only a draft purchase order can be placed.');
            }
            $locked->order_status = 'ordered';
            $locked->save();

            return $this->loadPurchase($locked);
        });
    }

    public function receive(PurchaseOrder $purchase, User $actor): PurchaseOrder
    {
        return DB::transaction(function () use ($purchase, $actor): PurchaseOrder {
            $locked = PurchaseOrder::query()->lockForUpdate()->findOrFail($purchase->getKey());
            if ($locked->order_status !== 'ordered') {
                abort(409, 'Only an ordered purchase can be received.');
            }
            $this->receiveItems($locked, $actor);
            $locked->order_status = 'received';
            $locked->save();

            return $this->loadPurchase($locked);
        });
    }

    public function void(PurchaseOrder $purchase, User $actor): PurchaseOrder
    {
        return DB::transaction(function () use ($purchase, $actor): PurchaseOrder {
            $locked = PurchaseOrder::query()->lockForUpdate()->findOrFail($purchase->getKey());
            if ($locked->order_status === 'cancelled' || $locked->status === 'void'
                || ! $this->isZero($locked->paid_amount)
                || $locked->payments()->exists()) {
                abort(409, 'A purchase order can only be cancelled before any supplier payment is recorded.');
            }
            if (! in_array($locked->order_status, ['draft', 'ordered', 'received'], true)) {
                abort(409, 'This purchase order cannot be cancelled.');
            }
            if ($locked->order_status === 'received') {
                $this->returnItems($locked, $actor, 'Purchase voided; goods returned to supplier.');
            }
            $locked->status = 'void';
            $locked->order_status = 'cancelled';
            $locked->save();

            return $this->loadPurchase($locked);
        });
    }

    public function pay(PurchaseOrder $purchase, User $actor, array $attributes): PurchaseOrder
    {
        return DB::transaction(function () use ($purchase, $actor, $attributes): PurchaseOrder {
            $locked = PurchaseOrder::query()->lockForUpdate()->findOrFail($purchase->getKey());
            if ($locked->order_status !== 'received' || $locked->status === 'void') {
                abort(409, 'Supplier payments can only be recorded for received purchases.');
            }
            $amount = (string) $attributes['amount'];
            $balance = $this->subtract($locked->total_amount, $locked->paid_amount, 14, 2);
            if (! $this->lessThanOrEqual($amount, $balance, 14, 2)) {
                throw ValidationException::withMessages([
                    'amount' => ['Payment cannot exceed the outstanding supplier balance.'],
                ]);
            }
            SupplierPayment::query()->create([
                ...$attributes,
                'purchase_order_id' => $locked->getKey(),
                'paid_by' => $actor->getKey(),
                'paid_at' => $attributes['paid_at'] ?? now(),
            ]);
            $newPaid = $this->add($locked->paid_amount, $amount, 14, 2);
            $locked->paid_amount = $newPaid;
            $locked->status = $this->lessThanOrEqual($locked->total_amount, $newPaid, 14, 2)
                ? 'paid'
                : 'partial';
            $locked->save();

            return $this->loadPurchase($locked);
        });
    }

    public function loadPurchase(PurchaseOrder $purchase, bool $includePayments = true): PurchaseOrder
    {
        $query = PurchaseOrder::query()
            ->select('purchase_orders.*')
            ->selectRaw("CAST(CASE WHEN order_status = 'received' AND status <> 'void' THEN total_amount - paid_amount ELSE 0 END AS DECIMAL(14, 2)) AS balance_due")
            ->with(['supplier', 'items.inventoryItem']);
        if ($includePayments) {
            $query->with(['payments.payer']);
        }

        return $query->findOrFail($purchase->getKey());
    }

    private function addItems(PurchaseOrder $purchase, array $items): void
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
                    'items' => ['Each purchase line must add a non-zero quantity or net weight.'],
                ]);
            }
            $rate = (string) $attributes['unit_rate'];
            $makingCharge = (string) ($attributes['making_charge'] ?? '0.00');
            $lineTotal = $this->lineTotal($netWeight, $rate, $quantity, $makingCharge);
            $purchase->items()->create([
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
        }
    }

    private function receiveItems(PurchaseOrder $purchase, User $actor): void
    {
        foreach ($purchase->items()->with('inventoryItem')->lockForUpdate()->get() as $line) {
            $item = $line->inventoryItem;
            if ($item === null || $item->trashed()) {
                abort(409, 'A purchase item is archived and its stock cannot be received.');
            }
            $this->inventory->adjust($item, $actor, [
                'quantity_delta' => $line->quantity,
                'net_weight_delta_g' => $line->net_weight_g,
                'unit_rate' => $line->unit_rate,
                'reference_type' => 'purchase_order',
                'reference_id' => $purchase->getKey(),
                'reference_code' => $purchase->purchase_number,
                'notes' => 'Stock received for purchase '.$purchase->purchase_number,
            ], 'purchase_receipt');
        }
    }

    private function returnItems(PurchaseOrder $purchase, User $actor, string $reason): void
    {
        foreach ($purchase->items()->with('inventoryItem')->lockForUpdate()->get() as $line) {
            $item = $line->inventoryItem;
            if ($item === null || $item->trashed()) {
                abort(409, 'A purchase item is archived and its stock cannot be returned.');
            }
            $this->inventory->adjust($item, $actor, [
                'quantity_delta' => $this->negative($line->quantity),
                'net_weight_delta_g' => $this->negative($line->net_weight_g),
                'unit_rate' => $line->unit_rate,
                'reference_type' => 'purchase_order',
                'reference_id' => $purchase->getKey(),
                'reference_code' => $purchase->purchase_number,
                'notes' => $reason,
            ], 'purchase_return');
        }
    }

    private function recalculate(PurchaseOrder $purchase): void
    {
        $subtotal = (string) DB::table('purchase_order_items')
            ->where('purchase_order_id', $purchase->getKey())
            ->selectRaw('CAST(COALESCE(SUM(line_total), 0) AS DECIMAL(14, 2)) AS subtotal')
            ->value('subtotal');
        $discount = (string) $purchase->discount_amount;
        if (! $this->lessThanOrEqual($discount, $subtotal, 14, 2)) {
            throw ValidationException::withMessages([
                'discount_amount' => ['Discount cannot exceed the purchase subtotal.'],
            ]);
        }
        $taxable = $this->subtract($subtotal, $discount, 14, 2);
        $tax = $this->taxAmount($taxable, (string) $purchase->tax_percent);
        $total = $this->add($taxable, $tax, 14, 2);
        if ($this->isZero($total)) {
            throw ValidationException::withMessages([
                'items' => ['A purchase must have a positive total after discounts and tax.'],
            ]);
        }
        $purchase->update(['subtotal' => $subtotal, 'tax_amount' => $tax, 'total_amount' => $total]);
    }

    private function lineTotal(string $weight, string $rate, string $quantity, string $makingCharge): string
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
