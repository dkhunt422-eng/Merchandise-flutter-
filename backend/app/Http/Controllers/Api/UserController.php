<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Access\ManagedUserRequest;
use App\Http\Resources\ManagedUserResource;
use App\Models\User;
use App\Services\AccessManagementService;
use Illuminate\Http\Request;

class UserController extends Controller
{
    public function __construct(private readonly AccessManagementService $access)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'q' => ['sometimes', 'string', 'max:120'],
            'status' => ['sometimes', 'string', 'in:active,inactive'],
            'role_id' => ['sometimes', 'integer', 'exists:roles,id'],
            'sort_by' => ['sometimes', 'string', 'in:name,email,created_at,is_active'],
            'sort_order' => ['sometimes', 'string', 'in:asc,desc'],
            'page' => ['sometimes', 'integer', 'min:1'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);
        $term = trim($filters['q'] ?? '');

        return ManagedUserResource::collection(
            User::query()
                ->with(['roles', 'employee'])
                ->when($term !== '', fn ($query) => $query->where(fn ($query) => $query
                    ->where('name', 'like', '%'.$term.'%')
                    ->orWhere('email', 'like', '%'.$term.'%')
                    ->orWhere('phone', 'like', '%'.$term.'%')))
                ->when(isset($filters['status']), fn ($query) => $query->where(
                    'is_active',
                    $filters['status'] === 'active',
                ))
                ->when(isset($filters['role_id']), fn ($query) => $query->whereHas(
                    'roles',
                    fn ($roles) => $roles->where('roles.id', $filters['role_id']),
                ))
                ->orderBy($filters['sort_by'] ?? 'name', $filters['sort_order'] ?? 'asc')
                ->paginate($filters['per_page'] ?? 20)
                ->withQueryString(),
        );
    }

    public function store(ManagedUserRequest $request)
    {
        $user = $this->access->createUser($request->user(), $request->validated());

        return (new ManagedUserResource($user))->response()->setStatusCode(201);
    }

    public function show(User $user): ManagedUserResource
    {
        return new ManagedUserResource($user->load(['roles', 'employee']));
    }

    public function update(ManagedUserRequest $request, User $user): ManagedUserResource
    {
        $updated = $this->access->updateUser($request->user(), $user, $request->validated());

        return new ManagedUserResource($updated);
    }

    public function destroy(Request $request, User $user)
    {
        $this->access->archiveUser($request->user(), $user);

        return response()->json(['data' => ['message' => 'User account archived.']]);
    }
}
