<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Billing\BillRequest;
use App\Http\Requests\Billing\PaymentRequest;
use App\Http\Resources\SalesBillResource;
use App\Models\SalesBill;
use App\Services\BillingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SalesBillController extends Controller
{
    public function __construct(private readonly BillingService $billing)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'status' => ['sometimes', 'string', 'in:issued,partial,paid,void'],
            'customer_id' => ['sometimes', 'integer', 'exists:customers,id'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'sort_by' => ['sometimes', 'string', 'in:bill_number,billed_at,total_amount,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        $bills = SalesBill::query()
            ->select('sales_bills.*')
            ->selectRaw('CAST(total_amount - paid_amount AS DECIMAL(14, 2)) AS balance_due')
            ->with('customer')
            ->withCount('payments')
            ->search($filters['q'] ?? null)
            ->when(isset($filters['status']), fn ($query) => $query->where('status', $filters['status']))
            ->when(isset($filters['customer_id']), fn ($query) => $query->where('customer_id', $filters['customer_id']))
            ->when(isset($filters['from']), fn ($query) => $query->whereDate('billed_at', '>=', $filters['from']))
            ->when(isset($filters['to']), fn ($query) => $query->whereDate('billed_at', '<=', $filters['to']))
            ->orderBy($filters['sort_by'] ?? 'billed_at', $filters['sort_order'] ?? 'desc')
            ->paginate($filters['per_page'] ?? 20)
            ->withQueryString();

        return SalesBillResource::collection($bills);
    }

    public function store(BillRequest $request): JsonResponse
    {
        $bill = $this->billing->create($request->user(), $request->validated());

        return (new SalesBillResource($bill))->response()->setStatusCode(201);
    }

    public function show(SalesBill $bill): SalesBillResource
    {
        return new SalesBillResource($this->billing->loadBill($bill));
    }

    public function update(BillRequest $request, SalesBill $bill): SalesBillResource
    {
        return new SalesBillResource(
            $this->billing->update($bill, $request->user(), $request->validated()),
        );
    }

    public function destroy(Request $request, SalesBill $bill): SalesBillResource
    {
        return new SalesBillResource($this->billing->void($bill, $request->user()));
    }

    public function payment(PaymentRequest $request, SalesBill $bill): SalesBillResource
    {
        return new SalesBillResource(
            $this->billing->receivePayment($bill, $request->user(), $request->validated()),
        );
    }
}
