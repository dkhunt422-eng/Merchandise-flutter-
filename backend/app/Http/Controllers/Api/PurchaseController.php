<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Purchasing\PurchaseRequest;
use App\Http\Requests\Purchasing\SupplierPaymentRequest;
use App\Http\Resources\PurchaseOrderResource;
use App\Models\PurchaseOrder;
use App\Services\PurchaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PurchaseController extends Controller
{
    public function __construct(private readonly PurchaseService $purchases)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'status' => ['sometimes', 'string', 'in:received,partial,paid,void'],
            'order_status' => ['sometimes', 'string', 'in:draft,ordered,received,cancelled'],
            'supplier_id' => ['sometimes', 'integer', 'exists:suppliers,id'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'sort_by' => ['sometimes', 'string', 'in:purchase_number,purchased_at,total_amount,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        $purchases = PurchaseOrder::query()
            ->select('purchase_orders.*')
            ->selectRaw("CAST(CASE WHEN order_status = 'received' AND status <> 'void' THEN total_amount - paid_amount ELSE 0 END AS DECIMAL(14, 2)) AS balance_due")
            ->with('supplier')
            ->withCount('payments')
            ->search($filters['q'] ?? null)
            ->when(isset($filters['status']), fn ($query) => $query->where('status', $filters['status']))
            ->when(($filters['status'] ?? null) === 'received', fn ($query) => $query->where('order_status', 'received'))
            ->when(isset($filters['order_status']), fn ($query) => $query->where('order_status', $filters['order_status']))
            ->when(isset($filters['supplier_id']), fn ($query) => $query->where('supplier_id', $filters['supplier_id']))
            ->when(isset($filters['from']), fn ($query) => $query->whereDate('purchased_at', '>=', $filters['from']))
            ->when(isset($filters['to']), fn ($query) => $query->whereDate('purchased_at', '<=', $filters['to']))
            ->orderBy($filters['sort_by'] ?? 'purchased_at', $filters['sort_order'] ?? 'desc')
            ->paginate($filters['per_page'] ?? 20)
            ->withQueryString();

        return PurchaseOrderResource::collection($purchases);
    }

    public function store(PurchaseRequest $request): JsonResponse
    {
        $purchase = $this->purchases->create($request->user(), $request->validated());

        return (new PurchaseOrderResource($purchase))->response()->setStatusCode(201);
    }

    public function show(PurchaseOrder $purchase): PurchaseOrderResource
    {
        return new PurchaseOrderResource($this->purchases->loadPurchase($purchase));
    }

    public function update(PurchaseRequest $request, PurchaseOrder $purchase): PurchaseOrderResource
    {
        return new PurchaseOrderResource(
            $this->purchases->update($purchase, $request->user(), $request->validated()),
        );
    }

    public function destroy(Request $request, PurchaseOrder $purchase): PurchaseOrderResource
    {
        return new PurchaseOrderResource($this->purchases->void($purchase, $request->user()));
    }

    public function order(PurchaseOrder $purchase): PurchaseOrderResource
    {
        return new PurchaseOrderResource($this->purchases->placeOrder($purchase));
    }

    public function receive(Request $request, PurchaseOrder $purchase): PurchaseOrderResource
    {
        return new PurchaseOrderResource($this->purchases->receive($purchase, $request->user()));
    }

    public function payment(SupplierPaymentRequest $request, PurchaseOrder $purchase): PurchaseOrderResource
    {
        return new PurchaseOrderResource(
            $this->purchases->pay($purchase, $request->user(), $request->validated()),
        );
    }
}
