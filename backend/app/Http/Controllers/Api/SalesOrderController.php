<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Billing\SalesOrderInvoiceRequest;
use App\Http\Requests\Billing\SalesOrderRequest;
use App\Http\Resources\SalesOrderResource;
use App\Models\SalesOrder;
use App\Services\SalesOrderService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SalesOrderController extends Controller
{
    public function __construct(private readonly SalesOrderService $orders)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'status' => ['sometimes', 'string', 'in:draft,confirmed,invoiced,cancelled'],
            'customer_id' => ['sometimes', 'integer', 'exists:customers,id'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'sort_by' => ['sometimes', 'string', 'in:order_number,order_date,total_amount,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);
        $orders = SalesOrder::query()
            ->with(['customer', 'bill'])
            ->search($filters['q'] ?? null)
            ->when(isset($filters['status']), fn ($query) => $query->where('status', $filters['status']))
            ->when(isset($filters['customer_id']), fn ($query) => $query->where('customer_id', $filters['customer_id']))
            ->when(isset($filters['from']), fn ($query) => $query->whereDate('order_date', '>=', $filters['from']))
            ->when(isset($filters['to']), fn ($query) => $query->whereDate('order_date', '<=', $filters['to']))
            ->orderBy($filters['sort_by'] ?? 'order_date', $filters['sort_order'] ?? 'desc')
            ->paginate($filters['per_page'] ?? 20)
            ->withQueryString();

        return SalesOrderResource::collection($orders);
    }

    public function store(SalesOrderRequest $request): JsonResponse
    {
        $order = $this->orders->create($request->user(), $request->validated());

        return (new SalesOrderResource($order))->response()->setStatusCode(201);
    }

    public function show(SalesOrder $salesOrder): SalesOrderResource
    {
        return new SalesOrderResource($this->orders->loadOrder($salesOrder));
    }

    public function update(SalesOrderRequest $request, SalesOrder $salesOrder): SalesOrderResource
    {
        return new SalesOrderResource($this->orders->update($salesOrder, $request->validated()));
    }

    public function destroy(SalesOrder $salesOrder): SalesOrderResource
    {
        return new SalesOrderResource($this->orders->deleteDraft($salesOrder));
    }

    public function confirm(SalesOrder $salesOrder): SalesOrderResource
    {
        return new SalesOrderResource($this->orders->confirm($salesOrder));
    }

    public function cancel(SalesOrder $salesOrder): SalesOrderResource
    {
        return new SalesOrderResource($this->orders->cancel($salesOrder));
    }

    public function invoice(SalesOrderInvoiceRequest $request, SalesOrder $salesOrder): SalesOrderResource
    {
        return new SalesOrderResource(
            $this->orders->invoice($salesOrder, $request->user(), $request->validated()),
        );
    }
}
