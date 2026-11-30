<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Production\AllocateMaterialRequest;
use App\Http\Requests\Production\CompleteProductionJobRequest;
use App\Http\Requests\Production\ProductionStageRequest;
use App\Http\Requests\Production\ProductionStatusRequest;
use App\Http\Requests\Production\RecordMaterialUseRequest;
use App\Http\Requests\Production\StoreProductionJobRequest;
use App\Http\Requests\Production\UpdateProductionJobRequest;
use App\Http\Resources\ProductionJobResource;
use App\Models\ProductionJob;
use App\Models\ProductionJobItem;
use App\Models\ProductionJobStage;
use App\Services\ProductionService;
use Illuminate\Http\Request;

class ProductionJobController extends Controller
{
    public function __construct(private readonly ProductionService $production)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'status' => ['sometimes', 'string', 'in:planned,in_progress,quality_check,completed,cancelled'],
            'priority' => ['sometimes', 'string', 'in:low,normal,high,urgent'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'sort_by' => ['sometimes', 'string', 'in:job_number,product_name,due_date,created_at'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return ProductionJobResource::collection(
            ProductionJob::query()
                ->with(['finishedItem', 'materials.inventoryItem', 'assignments.employee', 'stages', 'statusHistory'])
                ->search($filters['q'] ?? null)
                ->when(isset($filters['status']), fn ($query) => $query->where('status', $filters['status']))
                ->when(isset($filters['priority']), fn ($query) => $query->where('priority', $filters['priority']))
                ->when(isset($filters['from']), fn ($query) => $query->whereDate('due_date', '>=', $filters['from']))
                ->when(isset($filters['to']), fn ($query) => $query->whereDate('due_date', '<=', $filters['to']))
                ->orderBy($filters['sort_by'] ?? 'created_at', $filters['sort_order'] ?? 'desc')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function store(StoreProductionJobRequest $request)
    {
        $job = $this->production->create($request->user(), $request->validated());

        return (new ProductionJobResource($job))->response()->setStatusCode(201);
    }

    public function show(ProductionJob $job): ProductionJobResource
    {
        return new ProductionJobResource($this->production->loadJob($job));
    }

    public function update(UpdateProductionJobRequest $request, ProductionJob $job): ProductionJobResource
    {
        return new ProductionJobResource($this->production->update($job, $request->user(), $request->validated()));
    }

    public function destroy(ProductionJob $job)
    {
        $this->production->archive($job);

        return response()->json(['data' => ['message' => 'Production job archived.']]);
    }

    public function allocate(AllocateMaterialRequest $request, ProductionJob $job): ProductionJobResource
    {
        $this->production->allocateMaterial($job, $request->user(), $request->validated());

        return new ProductionJobResource($this->production->loadJob($job->refresh()));
    }

    public function recordUse(
        RecordMaterialUseRequest $request,
        ProductionJob $job,
        ProductionJobItem $material,
    ): ProductionJobResource {
        $this->production->recordMaterialUse($job, $material, $request->validated());

        return new ProductionJobResource($this->production->loadJob($job->refresh()));
    }

    public function status(ProductionStatusRequest $request, ProductionJob $job): ProductionJobResource
    {
        return new ProductionJobResource($this->production->transition(
            $job,
            $request->user(),
            $request->validated('status'),
            $request->validated('notes'),
        ));
    }

    public function updateStage(
        ProductionStageRequest $request,
        ProductionJob $job,
        ProductionJobStage $stage,
    ): ProductionJobResource {
        $this->production->updateStage(
            $job,
            $stage,
            $request->user(),
            $request->validated('status'),
            $request->validated('notes'),
        );

        return new ProductionJobResource($this->production->loadJob($job->refresh()));
    }

    public function complete(CompleteProductionJobRequest $request, ProductionJob $job): ProductionJobResource
    {
        return new ProductionJobResource($this->production->complete(
            $job,
            $request->user(),
            $request->validated(),
        ));
    }
}
