<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Inventory\AdjustStockRequest;
use App\Http\Requests\Inventory\StoreInventoryItemRequest;
use App\Http\Requests\Inventory\UpdateInventoryItemRequest;
use App\Http\Resources\InventoryItemResource;
use App\Http\Resources\StockTransactionResource;
use App\Models\InventoryItem;
use App\Models\ProductionJob;
use App\Models\ProductionJobItem;
use App\Models\PurchaseOrderItem;
use App\Models\SalesBillItem;
use App\Services\InventoryService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventoryController extends Controller
{
    public function __construct(private readonly InventoryService $inventory)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'category_id' => ['sometimes', 'integer', 'exists:inventory_categories,id'],
            'low_stock' => ['sometimes', 'boolean'],
            'sort_by' => ['sometimes', 'string', 'in:name,sku,quantity_on_hand,net_weight_on_hand_g,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        $lowStock = filter_var($filters['low_stock'] ?? false, FILTER_VALIDATE_BOOLEAN);

        $items = InventoryItem::query()
            ->with('category')
            ->search($filters['q'] ?? null)
            ->when(isset($filters['category_id']), fn ($query) => $query->where('category_id', $filters['category_id']))
            ->when($lowStock, fn ($query) => $query->lowStock())
            ->orderBy($filters['sort_by'] ?? 'name', $filters['sort_order'] ?? 'asc')
            ->paginate($filters['per_page'] ?? 20)
            ->withQueryString();

        return InventoryItemResource::collection($items);
    }

    public function store(StoreInventoryItemRequest $request): JsonResponse
    {
        $item = $this->inventory->create($request->user(), $request->validated());

        return (new InventoryItemResource($item))
            ->response()
            ->setStatusCode(201);
    }

    public function show(InventoryItem $inventoryItem): InventoryItemResource
    {
        return new InventoryItemResource($inventoryItem->load('category'));
    }

    public function update(UpdateInventoryItemRequest $request, InventoryItem $inventoryItem): InventoryItemResource
    {
        return new InventoryItemResource(
            $this->inventory->update($inventoryItem, $request->user(), $request->validated()),
        );
    }

    public function destroy(InventoryItem $inventoryItem): JsonResponse
    {
        $activeProductionReference = ProductionJobItem::query()
            ->where('inventory_item_id', $inventoryItem->getKey())
            ->whereHas('job', fn ($query) => $query->whereIn('status', ['planned', 'in_progress', 'quality_check']))
            ->exists()
            || ProductionJob::query()
                ->where('finished_item_id', $inventoryItem->getKey())
                ->whereIn('status', ['planned', 'in_progress', 'quality_check'])
                ->exists();

        $unpaidBillReference = SalesBillItem::query()
            ->where('inventory_item_id', $inventoryItem->getKey())
            ->whereHas('bill', fn ($query) => $query->where('status', 'issued'))
            ->exists();

        $unpaidPurchaseReference = PurchaseOrderItem::query()
            ->where('inventory_item_id', $inventoryItem->getKey())
            ->whereHas('purchase', fn ($query) => $query->where('status', 'received'))
            ->exists();

        if ($activeProductionReference || $unpaidBillReference || $unpaidPurchaseReference) {
            abort(409, 'This inventory item is used by an active production job or unpaid purchase/sales record. Resolve those records first.');
        }

        $inventoryItem->delete();

        return response()->json(['data' => ['message' => 'Inventory item archived.']]);
    }

    public function transactions(Request $request, InventoryItem $inventoryItem)
    {
        $filters = $request->validate([
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return StockTransactionResource::collection(
            $inventoryItem->transactions()
                ->with('user')
                ->latest('id')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function adjust(AdjustStockRequest $request, InventoryItem $inventoryItem): InventoryItemResource
    {
        $item = $this->inventory->adjust(
            $inventoryItem,
            $request->user(),
            $request->validated(),
        );

        return new InventoryItemResource($item);
    }
}
