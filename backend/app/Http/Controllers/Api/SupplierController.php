<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Business\PartyHistoryRequest;
use App\Http\Requests\Business\SupplierRequest;
use App\Http\Resources\SupplierResource;
use App\Models\Supplier;
use App\Services\PartyAccountService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SupplierController extends Controller
{
    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'sort_by' => ['sometimes', 'string', 'in:name,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return SupplierResource::collection(
            Supplier::query()
                ->search($filters['q'] ?? null)
                ->orderBy($filters['sort_by'] ?? 'name', $filters['sort_order'] ?? 'asc')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function store(SupplierRequest $request)
    {
        $supplier = Supplier::query()->create($request->validated());

        return (new SupplierResource($supplier))->response()->setStatusCode(201);
    }

    public function show(Supplier $supplier): SupplierResource
    {
        return new SupplierResource($supplier);
    }

    public function account(Request $request, Supplier $supplier, PartyAccountService $accounts): JsonResponse
    {
        return response()->json(['data' => $accounts->supplierAccount($supplier, $request->user())]);
    }

    public function history(
        PartyHistoryRequest $request,
        Supplier $supplier,
        PartyAccountService $accounts,
    ): JsonResponse {
        $filters = $request->validated();
        $type = $filters['type'];
        abort_if(! in_array($type, ['purchases', 'payments'], true), 404);
        abort_unless($request->user()->hasPermissionTo('purchases.view'), 403);

        return response()->json($accounts->supplierHistory(
            $supplier,
            $type,
            $filters['per_page'] ?? 20,
        ));
    }

    public function update(SupplierRequest $request, Supplier $supplier): SupplierResource
    {
        $supplier->update($request->validated());

        return new SupplierResource($supplier->refresh());
    }

    public function destroy(Supplier $supplier)
    {
        $supplier->delete();

        return response()->json(['data' => ['message' => 'Supplier archived.']]);
    }
}
