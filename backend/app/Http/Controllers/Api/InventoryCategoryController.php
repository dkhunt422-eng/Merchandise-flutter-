<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Inventory\InventoryCategoryRequest;
use App\Http\Resources\InventoryCategoryResource;
use App\Models\InventoryCategory;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class InventoryCategoryController extends Controller
{
    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return InventoryCategoryResource::collection(
            InventoryCategory::query()
                ->search($filters['q'] ?? null)
                ->orderBy('name')
                ->paginate($filters['per_page'] ?? 100)
                ->withQueryString(),
        );
    }

    public function store(InventoryCategoryRequest $request): JsonResponse
    {
        $attributes = $request->validated();
        $category = InventoryCategory::query()->create($attributes);

        return (new InventoryCategoryResource($category))->response()->setStatusCode(201);
    }

    public function update(InventoryCategoryRequest $request, InventoryCategory $inventoryCategory): InventoryCategoryResource
    {
        $attributes = $request->validated();
        $inventoryCategory->update($attributes);

        return new InventoryCategoryResource($inventoryCategory->refresh());
    }

    public function destroy(InventoryCategory $inventoryCategory): JsonResponse
    {
        if ($inventoryCategory->items()->exists()) {
            return response()->json([
                'message' => 'This category still has inventory items. Reassign those items before archiving it.',
            ], 409);
        }

        $inventoryCategory->delete();

        return response()->json(['data' => ['message' => 'Inventory category archived.']]);
    }
}
