<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Access\RoleRequest;
use App\Http\Resources\PermissionResource;
use App\Http\Resources\RoleResource;
use App\Models\Permission;
use App\Models\Role;
use App\Services\AccessManagementService;
use Illuminate\Http\Request;

class RoleController extends Controller
{
    public function __construct(private readonly AccessManagementService $access)
    {
    }

    public function index()
    {
        return RoleResource::collection(
            Role::query()->with('permissions')->withCount('users')->orderBy('name')->get(),
        );
    }

    public function permissions(Request $request)
    {
        $filters = $request->validate([
            'module' => ['sometimes', 'string', 'max:80'],
        ]);

        return PermissionResource::collection(
            Permission::query()
                ->when(isset($filters['module']), fn ($query) => $query->where('module', $filters['module']))
                ->orderBy('module')
                ->orderBy('name')
                ->get(),
        );
    }

    public function store(RoleRequest $request)
    {
        $role = $this->access->saveRole(null, $request->validated());

        return (new RoleResource($role))->response()->setStatusCode(201);
    }

    public function show(Role $role): RoleResource
    {
        return new RoleResource($role->load('permissions')->loadCount('users'));
    }

    public function update(RoleRequest $request, Role $role): RoleResource
    {
        $updated = $this->access->saveRole($role, $request->validated());

        return new RoleResource($updated);
    }

    public function destroy(Role $role)
    {
        $this->access->deleteRole($role);

        return response()->json(['data' => ['message' => 'Role deleted.']]);
    }
}
