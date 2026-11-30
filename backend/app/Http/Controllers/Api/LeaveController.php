<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Workforce\ReviewLeaveRequest;
use App\Http\Requests\Workforce\StoreLeaveRequest;
use App\Http\Resources\LeaveRequestResource;
use App\Models\LeaveRequest;
use App\Services\LeaveService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class LeaveController extends Controller
{
    public function __construct(private readonly LeaveService $leaves)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'status' => ['sometimes', 'string', 'in:pending,approved,rejected,cancelled'],
            'employee_id' => ['sometimes', 'integer', 'exists:employees,id'],
            'from' => ['sometimes', 'date'],
            'to' => ['sometimes', 'date', 'after_or_equal:from'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);
        $user = $request->user();
        $canReview = $user->hasPermissionTo('leaves.approve');
        $query = LeaveRequest::query()->with('employee:id,employee_code,name,job_title');

        if ($canReview) {
            $query->when(isset($filters['employee_id']), fn ($builder) => $builder->where('employee_id', $filters['employee_id']));
        } else {
            $employeeId = $user->employee()->value('id');
            $query->where('employee_id', $employeeId ?? 0);
        }

        return LeaveRequestResource::collection(
            $query
                ->when(isset($filters['status']), fn ($builder) => $builder->where('status', $filters['status']))
                ->when(isset($filters['from']), fn ($builder) => $builder->whereDate('end_date', '>=', $filters['from']))
                ->when(isset($filters['to']), fn ($builder) => $builder->whereDate('start_date', '<=', $filters['to']))
                ->orderByDesc('created_at')
                ->paginate($filters['per_page'] ?? 25)
                ->withQueryString(),
        );
    }

    public function store(StoreLeaveRequest $request): JsonResponse
    {
        $leave = $this->leaves->create($request->user(), $request->validated());

        return (new LeaveRequestResource($leave))->response()->setStatusCode(201);
    }

    public function update(StoreLeaveRequest $request, LeaveRequest $leave): LeaveRequestResource
    {
        return new LeaveRequestResource(
            $this->leaves->updatePending($leave, $request->user(), $request->validated()),
        );
    }

    public function approve(ReviewLeaveRequest $request, LeaveRequest $leave): LeaveRequestResource
    {
        return new LeaveRequestResource(
            $this->leaves->review($leave, $request->user(), 'approved', $request->validated('reviewer_notes')),
        );
    }

    public function reject(ReviewLeaveRequest $request, LeaveRequest $leave): LeaveRequestResource
    {
        $notes = trim((string) $request->validated('reviewer_notes'));
        if ($notes === '') {
            throw ValidationException::withMessages([
                'reviewer_notes' => ['A reason is required when rejecting a leave request.'],
            ]);
        }

        return new LeaveRequestResource(
            $this->leaves->review($leave, $request->user(), 'rejected', $notes),
        );
    }
}
