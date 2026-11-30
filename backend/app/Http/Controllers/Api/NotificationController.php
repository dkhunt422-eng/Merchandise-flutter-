<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\NotificationRequest;
use App\Http\Resources\AppNotificationResource;
use App\Models\AppNotification;
use App\Services\NotificationService;
use Illuminate\Http\Request;

class NotificationController extends Controller
{
    public function __construct(private readonly NotificationService $notifications)
    {
    }

    public function index(Request $request)
    {
        $filters = $request->validate([
            'status' => ['sometimes', 'string', 'in:all,unread,read'],
            'type' => ['sometimes', 'string', 'max:40'],
            'per_page' => ['sometimes', 'integer', 'between:1,100'],
        ]);

        return AppNotificationResource::collection(
            AppNotification::query()
                ->visibleTo($request->user())
                ->with('creator')
                ->when(($filters['status'] ?? 'all') === 'unread', fn ($query) => $query->whereNull('read_at'))
                ->when(($filters['status'] ?? 'all') === 'read', fn ($query) => $query->whereNotNull('read_at'))
                ->when(isset($filters['type']), fn ($query) => $query->where('type', $filters['type']))
                ->latest('created_at')
                ->paginate($filters['per_page'] ?? 30)
                ->withQueryString(),
        );
    }

    public function store(NotificationRequest $request)
    {
        $notification = $this->notifications->create($request->user(), $request->validated());

        return (new AppNotificationResource($notification))->response()->setStatusCode(201);
    }

    public function markRead(Request $request, AppNotification $notification): AppNotificationResource
    {
        return new AppNotificationResource(
            $this->notifications->markRead($request->user(), (int) $notification->getKey()),
        );
    }

    public function markAllRead(Request $request)
    {
        return response()->json(['data' => ['updated' => $this->notifications->markAllRead($request->user())]]);
    }

    public function dismiss(Request $request, AppNotification $notification)
    {
        $this->notifications->dismiss($request->user(), (int) $notification->getKey());

        return response()->json(['data' => ['message' => 'Notification dismissed.']]);
    }

    public function clearRead(Request $request)
    {
        return response()->json(['data' => ['deleted' => $this->notifications->clearRead($request->user())]]);
    }
}
