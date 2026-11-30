<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Business\PartyHistoryRequest;
use App\Http\Requests\Business\CustomerRequest;
use App\Http\Resources\CustomerResource;
use App\Models\Customer;
use App\Services\PartyAccountService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CustomerController extends Controller
{
    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'customer_type' => ['sometimes', 'string', 'in:retail,wholesale,other'],
            'sort_by' => ['sometimes', 'string', 'in:name,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return CustomerResource::collection(
            Customer::query()
                ->search($filters['q'] ?? null)
                ->when(isset($filters['customer_type']), fn ($query) => $query->where('customer_type', $filters['customer_type']))
                ->orderBy($filters['sort_by'] ?? 'name', $filters['sort_order'] ?? 'asc')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function store(CustomerRequest $request)
    {
        $customer = Customer::query()->create($request->validated());

        return (new CustomerResource($customer))->response()->setStatusCode(201);
    }

    public function show(Customer $customer): CustomerResource
    {
        return new CustomerResource($customer);
    }

    public function account(Request $request, Customer $customer, PartyAccountService $accounts): JsonResponse
    {
        return response()->json(['data' => $accounts->customerAccount($customer, $request->user())]);
    }

    public function history(
        PartyHistoryRequest $request,
        Customer $customer,
        PartyAccountService $accounts,
    ): JsonResponse {
        $filters = $request->validated();
        $type = $filters['type'];
        $permission = match ($type) {
            'orders' => 'sales_orders.view',
            'bills', 'payments' => 'bills.view',
            default => null,
        };
        abort_if($permission === null, 404);
        abort_unless($request->user()->hasPermissionTo($permission), 403);

        return response()->json($accounts->customerHistory(
            $customer,
            $type,
            $filters['per_page'] ?? 20,
        ));
    }

    public function update(CustomerRequest $request, Customer $customer): CustomerResource
    {
        $customer->update($request->validated());

        return new CustomerResource($customer->refresh());
    }

    public function destroy(Customer $customer)
    {
        $customer->delete();

        return response()->json(['data' => ['message' => 'Customer archived.']]);
    }
}
