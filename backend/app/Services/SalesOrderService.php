<?php

namespace App\Services;

use App\Models\InventoryItem;
use App\Models\Customer;
use App\Models\SalesBill;
use App\Models\SalesOrder;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class SalesOrderService
{
    public function __construct(private readonly BillingService $billing)
    {
    }

    public function create(User $actor, array $attributes): SalesOrder
    {
        return DB::transaction(function () use ($actor, $attributes): SalesOrder {
            $items = $attributes['items'];
            unset($attributes['items']);
            Customer::query()->lockForUpdate()->findOrFail($attributes['customer_id']);
            $order = SalesOrder::query()->create([
                ...$attributes,
                'subtotal' => '0.00',
                'discount_amount' => (string) ($attributes['discount_amount'] ?? '0.00'),
                'tax_percent' => (string) ($attributes['tax_percent'] ?? '0.000'),
                'tax_amount' => '0.00',
                'total_amount' => '0.00',
                'status' => 'draft',
                'created_by' => $actor->getKey(),
            ]);
            $this->replaceItems($order, $items);

            return $this->loadOrder($order);
        });
    }

    public function update(SalesOrder $order, array $attributes): SalesOrder
    {
        return DB::transaction(function () use ($order, $attributes): SalesOrder {
            $locked = SalesOrder::query()->lockForUpdate()->findOrFail($order->getKey());
            $this->ensureDraft($locked);
            $items = $attributes['items'];
            unset($attributes['items']);
            Customer::query()->lockForUpdate()->findOrFail($attributes['customer_id']);
            $locked->items()->delete();
            $locked->update([
                ...$attributes,
                'discount_amount' => (string) ($attributes['discount_amount'] ?? '0.00'),
                'tax_percent' => (string) ($attributes['tax_percent'] ?? '0.000'),
            ]);
            $this->replaceItems($locked, $items);

            return $this->loadOrder($locked);
        });
    }

    public function confirm(SalesOrder $order): SalesOrder
    {
        return DB::transaction(function () use ($order): SalesOrder {
            $locked = SalesOrder::query()->lockForUpdate()->findOrFail($order->getKey());
            $this->ensureDraft($locked);
            $locked->status = 'confirmed';
            $locked->save();

            return $this->loadOrder($locked);
        });
    }

    public function cancel(SalesOrder $order): SalesOrder
    {
        return DB::transaction(function () use ($order): SalesOrder {
            $locked = SalesOrder::query()->lockForUpdate()->findOrFail($order->getKey());
            if (! in_array($locked->status, ['draft', 'confirmed'], true)) {
                abort(409, 'Only a draft or confirmed order can be cancelled.');
            }
            $locked->status = 'cancelled';
            $locked->save();

            return $this->loadOrder($locked);
        });
    }

    public function deleteDraft(SalesOrder $order): SalesOrder
    {
        return DB::transaction(function () use ($order): SalesOrder {
            $locked = SalesOrder::query()->lockForUpdate()->findOrFail($order->getKey());
            $this->ensureDraft($locked);
            $locked->delete();

            return $locked->load(['customer', 'items.inventoryItem', 'bill']);
        });
    }

    public function invoice(SalesOrder $order, User $actor, array $invoiceAttributes): SalesOrder
    {
        return DB::transaction(function () use ($order, $actor, $invoiceAttributes): SalesOrder {
            $locked = SalesOrder::query()->lockForUpdate()->findOrFail($order->getKey());
            if ($locked->status !== 'confirmed' || $locked->sales_bill_id !== null) {
                abort(409, 'Only a confirmed order without an invoice can be invoiced.');
            }
            $locked->load('items');
            $dueDate = $invoiceAttributes['due_date'] ?? $locked->due_date?->toDateString();
            if ($dueDate !== null && strtotime($dueDate) < strtotime($invoiceAttributes['billed_at'])) {
                $dueDate = null;
            }
            $bill = $this->billing->create($actor, [
                ...$invoiceAttributes,
                'customer_id' => $locked->customer_id,
                'due_date' => $dueDate,
                'discount_amount' => $locked->discount_amount,
                'tax_percent' => $locked->tax_percent,
                'notes' => $locked->notes,
                'items' => $locked->items->map(fn ($line): array => [
                    'inventory_item_id' => $line->inventory_item_id,
                    'quantity' => $line->quantity,
                    'gross_weight_g' => $line->gross_weight_g,
                    'net_weight_g' => $line->net_weight_g,
                    'unit_rate' => $line->unit_rate,
                    'making_charge' => $line->making_charge,
                ])->all(),
            ]);
            $locked->update(['status' => 'invoiced', 'sales_bill_id' => $bill->getKey()]);

            return $this->loadOrder($locked);
        });
    }

    public function loadOrder(SalesOrder $order): SalesOrder
    {
        return SalesOrder::query()
            ->with(['customer', 'items.inventoryItem', 'bill'])
            ->findOrFail($order->getKey());
    }

    private function replaceItems(SalesOrder $order, array $items): void
    {
        $lineTotals = [];
        foreach ($items as $attributes) {
            $item = InventoryItem::query()->lockForUpdate()->findOrFail($attributes['inventory_item_id']);
            $quantity = (string) $attributes['quantity'];
            $weight = (string) $attributes['net_weight_g'];
            if ($this->isZero($quantity) && $this->isZero($weight)) {
                throw ValidationException::withMessages([
                    'items' => ['Each order line must use a non-zero quantity or net weight.'],
                ]);
            }
            $grossWeight = isset($attributes['gross_weight_g'])
                ? (string) $attributes['gross_weight_g']
                : null;
            $rate = (string) $attributes['unit_rate'];
            $making = (string) ($attributes['making_charge'] ?? $item->making_charge ?? '0.00');
            $lineTotal = $this->billing->calculateLineTotal($weight, $rate, $quantity, $making);
            $order->items()->create([
                'inventory_item_id' => $item->getKey(),
                'item_name' => $item->name,
                'sku' => $item->sku,
                'quantity' => $quantity,
                'gross_weight_g' => $grossWeight,
                'net_weight_g' => $weight,
                'unit_rate' => $rate,
                'making_charge' => $making,
                'line_total' => $lineTotal,
            ]);
            $lineTotals[] = $lineTotal;
        }
        $totals = $this->billing->calculateTotals(
            $lineTotals,
            (string) $order->discount_amount,
            (string) $order->tax_percent,
        );
        $order->update($totals);
    }

    private function ensureDraft(SalesOrder $order): void
    {
        if ($order->status !== 'draft') {
            abort(409, 'Only a draft order can be edited or deleted.');
        }
    }

    private function isZero(string $value): bool
    {
        return preg_match('/^[+-]?0*(?:\.0*)?$/D', trim($value)) === 1;
    }
}
