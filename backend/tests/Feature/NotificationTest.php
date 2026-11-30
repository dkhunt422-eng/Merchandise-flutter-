<?php

namespace Tests\Feature;

use App\Models\AppNotification;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_users_can_read_and_clear_only_their_own_notifications(): void
    {
        $manager = $this->userWithPermissions(['notifications.manage', 'notifications.view']);
        $employee = $this->userWithPermissions(['notifications.view']);
        $other = $this->userWithPermissions(['notifications.view']);
        Sanctum::actingAs($manager);

        $firstId = $this->postJson('/api/v1/notifications', [
            'user_id' => $employee->id,
            'title' => 'Low stock',
            'message' => 'Silver wire is below its reorder point.',
            'type' => 'inventory',
        ])->assertCreated()->json('data.id');
        $secondId = $this->postJson('/api/v1/notifications', [
            'user_id' => $employee->id,
            'title' => 'Production complete',
            'message' => 'Job RSI-120 is ready for quality review.',
            'type' => 'production',
        ])->assertCreated()->json('data.id');

        Sanctum::actingAs($other);
        $this->postJson("/api/v1/notifications/{$secondId}/read")->assertForbidden();

        Sanctum::actingAs($employee);
        $this->getJson('/api/v1/notifications?status=unread')
            ->assertOk()->assertJsonCount(2, 'data');
        $this->postJson("/api/v1/notifications/{$firstId}/read")
            ->assertOk()->assertJsonPath('data.is_read', true);
        $this->postJson('/api/v1/notifications/read-all')
            ->assertOk()->assertJsonPath('data.updated', 1);
        $this->deleteJson('/api/v1/notifications/read')
            ->assertOk()->assertJsonPath('data.deleted', 2);
        $this->assertSame(0, AppNotification::query()->visibleTo($employee)->count());

        Sanctum::actingAs($other);
        $this->getJson('/api/v1/notifications')->assertOk()->assertJsonCount(0, 'data');
        $this->postJson("/api/v1/notifications/{$secondId}/read")->assertNotFound();
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Notification User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Notify Role '.uniqid(), 'slug' => 'notify-'.uniqid()]);
        foreach ($permissionSlugs as $slug) {
            $permission = Permission::query()->firstOrCreate(
                ['slug' => $slug],
                ['name' => $slug, 'module' => explode('.', $slug, 2)[0]],
            );
            $role->permissions()->attach($permission->id);
        }
        $user->roles()->attach($role->id);

        return $user;
    }
}
