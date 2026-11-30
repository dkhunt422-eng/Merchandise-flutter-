<?php

namespace App\Services;

use App\Models\InventoryItem;
use App\Models\StockTransaction;
use App\Models\AppNotification;
use App\Models\User;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class InventoryService
{
    public function create(User $actor, array $attributes): InventoryItem
    {
        return DB::transaction(function () use ($actor, $attributes): InventoryItem {
            $openingQuantity = (string) ($attributes['opening_quantity'] ?? '0');
            $openingWeight = (string) ($attributes['opening_net_weight_g'] ?? '0');
            unset($attributes['opening_quantity'], $attributes['opening_net_weight_g']);

            $item = InventoryItem::query()->create([
                ...$attributes,
                'quantity_on_hand' => $openingQuantity,
                'net_weight_on_hand_g' => $openingWeight,
            ]);

            if (! $this->isZero($openingQuantity) || ! $this->isZero($openingWeight)) {
                $this->recordTransaction($item, $actor, [
                    'type' => 'opening',
                    'quantity_delta' => $openingQuantity,
                    'net_weight_delta_g' => $openingWeight,
                    'notes' => 'Opening balance',
                ]);
            }

            if ($this->isLowStock($item)) {
                $this->notifyLowStock($actor, $item);
            }

            return $item->load('category');
        });
    }

    public function update(InventoryItem $item, User $actor, array $attributes): InventoryItem
    {
        return DB::transaction(function () use ($item, $actor, $attributes): InventoryItem {
            $locked = InventoryItem::query()->lockForUpdate()->findOrFail($item->getKey());
            $wasLowStock = $this->isLowStock($locked);
            $locked->fill($attributes)->save();

            if (! $wasLowStock && $this->isLowStock($locked)) {
                $this->notifyLowStock($actor, $locked);
            }

            return $locked->load('category');
        });
    }

    public function adjust(
        InventoryItem $item,
        User $actor,
        array $adjustment,
        string $movementType = 'adjustment',
    ): InventoryItem
    {
        return DB::transaction(function () use ($item, $actor, $adjustment, $movementType): InventoryItem {
            $lockedItem = InventoryItem::query()->lockForUpdate()->find($item->getKey());

            if ($lockedItem === null) {
                throw (new ModelNotFoundException())->setModel(InventoryItem::class, [$item->getKey()]);
            }

            $quantityDelta = (string) $adjustment['quantity_delta'];
            $weightDelta = (string) $adjustment['net_weight_delta_g'];

            if ($this->isZero($quantityDelta) && $this->isZero($weightDelta)) {
                throw ValidationException::withMessages([
                    'quantity_delta' => ['Enter a non-zero quantity or weight adjustment.'],
                ]);
            }

            $wasLowStock = $this->isLowStock($lockedItem);

            $next = DB::selectOne(
                'SELECT quantity_on_hand + CAST(? AS DECIMAL(14, 3)) AS next_quantity, '
                .'net_weight_on_hand_g + CAST(? AS DECIMAL(16, 3)) AS next_net_weight '
                .'FROM inventory_items WHERE id = ?',
                [$quantityDelta, $weightDelta, $lockedItem->getKey()],
            );

            if ($this->isNegative((string) $next->next_quantity)
                || $this->isNegative((string) $next->next_net_weight)) {
                throw ValidationException::withMessages([
                    'quantity_delta' => ['An adjustment cannot reduce stock below zero.'],
                ]);
            }

            DB::update(
                'UPDATE inventory_items SET '
                .'quantity_on_hand = quantity_on_hand + CAST(? AS DECIMAL(14, 3)), '
                .'net_weight_on_hand_g = net_weight_on_hand_g + CAST(? AS DECIMAL(16, 3)), '
                .'updated_at = ? WHERE id = ?',
                [$quantityDelta, $weightDelta, now(), $lockedItem->getKey()],
            );

            $this->recordTransaction($lockedItem, $actor, [
                ...$adjustment,
                'type' => $movementType,
                'quantity_delta' => $quantityDelta,
                'net_weight_delta_g' => $weightDelta,
            ]);

            $updatedItem = $lockedItem->refresh();
            if (! $wasLowStock && $this->isLowStock($updatedItem)) {
                $this->notifyLowStock($actor, $updatedItem);
            }

            return $updatedItem->load('category');
        });
    }

    private function isLowStock(InventoryItem $item): bool
    {
        $reorderLevel = (string) $item->reorder_level;
        if ($this->isZero($reorderLevel)) {
            return false;
        }

        $result = DB::selectOne(
            'SELECT CAST(? AS DECIMAL(14, 3)) <= CAST(? AS DECIMAL(14, 3)) AS is_low_stock',
            [(string) $item->quantity_on_hand, $reorderLevel],
        );

        return (int) $result->is_low_stock === 1;
    }

    private function notifyLowStock(User $actor, InventoryItem $item): void
    {
        $recipients = User::query()
            ->where('is_active', true)
            ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'inventory.view'))
            ->whereHas('roles.permissions', fn ($query) => $query->where('slug', 'notifications.view'))
            ->pluck('id');

        if ($recipients->isEmpty()) {
            return;
        }

        $now = now();
        $message = $item->name.' ('.$item->sku.') has '.$item->quantity_on_hand.' '
            .$item->unit.' on hand, at or below its reorder level of '.$item->reorder_level.'.';

        AppNotification::query()->insert($recipients->map(fn ($recipientId) => [
            'user_id' => $recipientId,
            'title' => Str::limit('Low stock: '.$item->name, 180, ''),
            'message' => $message,
            'type' => 'inventory',
            'created_by' => $actor->getKey(),
            'created_at' => $now,
            'updated_at' => $now,
        ])->all());
    }

    private function recordTransaction(InventoryItem $item, User $actor, array $attributes): StockTransaction
    {
        return $item->transactions()->create([
            ...$attributes,
            'user_id' => $actor->getKey(),
        ]);
    }

    private function isZero(string $value): bool
    {
        return preg_match('/^[+-]?0*(?:\.0*)?$/D', trim($value)) === 1;
    }

    private function isNegative(string $value): bool
    {
        $value = trim($value);

        return str_starts_with($value, '-') && ! $this->isZero($value);
    }
}
