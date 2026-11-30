<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Audit\AuditLogQueryRequest;
use App\Http\Resources\AuditLogResource;
use App\Models\AuditLog;
use Illuminate\Database\Eloquent\Builder;

class AuditLogController extends Controller
{
    public function index(AuditLogQueryRequest $request)
    {
        $filters = $request->validated();
        $query = AuditLog::query()
            ->with('actor:id,name,email')
            ->when(isset($filters['actor_id']), fn (Builder $query) => $query->where('user_id', $filters['actor_id']))
            ->when(isset($filters['event']), fn (Builder $query) => $query->where('event', $filters['event']))
            ->when(isset($filters['http_method']), fn (Builder $query) => $query->where('http_method', $filters['http_method']))
            ->when(isset($filters['from']), fn (Builder $query) => $query->whereDate('created_at', '>=', $filters['from']))
            ->when(isset($filters['to']), fn (Builder $query) => $query->whereDate('created_at', '<=', $filters['to']))
            ->when(isset($filters['q']), function (Builder $query) use ($filters): void {
                $term = '%'.str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], $filters['q']).'%';
                $query->where(function (Builder $query) use ($term): void {
                    $query->where('event', 'like', $term)
                        ->orWhere('route', 'like', $term)
                        ->orWhere('subject_type', 'like', $term)
                        ->orWhere('subject_id', 'like', $term)
                        ->orWhereRaw('CAST(payload AS CHAR) LIKE ?', [$term])
                        ->orWhere('ip_address', 'like', $term)
                        ->orWhereHas('actor', fn (Builder $actor) => $actor
                            ->where('name', 'like', $term)
                            ->orWhere('email', 'like', $term));
                });
            })
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($filters['per_page'] ?? 25)
            ->withQueryString();

        return AuditLogResource::collection($query);
    }
}
