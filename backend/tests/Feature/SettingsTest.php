<?php

namespace Tests\Feature;

use App\Models\Permission;
use App\Models\Role;
use App\Models\Setting;
use App\Models\User;
use App\Models\UserPreference;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class SettingsTest extends TestCase
{
    use RefreshDatabase;

    public function test_business_profile_is_persisted_and_requires_settings_management_to_edit(): void
    {
        $user = $this->userWithPermissions(['settings.view', 'settings.manage']);
        Sanctum::actingAs($user);

        $this->getJson('/api/v1/settings/business-profile')
            ->assertOk()
            ->assertJsonPath('data.business_name', 'Raj Silver Industries')
            ->assertJsonPath('data.country', 'India');

        $this->putJson('/api/v1/settings/business-profile', [
            'business_name' => 'Raj Silver Workshop',
            'legal_name' => 'Raj Silver Industries Pvt Ltd',
            'email' => 'office@example.com',
            'phone' => '+91 98765 43210',
            'tax_id' => 'GST-EXAMPLE',
            'address' => '12 Silver Market',
            'city' => 'Jaipur',
            'state' => 'Rajasthan',
            'postal_code' => '302001',
            'country' => 'India',
        ])->assertOk()->assertJsonPath('data.business_name', 'Raj Silver Workshop');

        $this->assertDatabaseHas('settings', [
            'key' => 'business_name',
            'value' => 'Raj Silver Workshop',
            'updated_by' => $user->id,
        ]);

        Sanctum::actingAs($this->userWithPermissions(['settings.view']));
        $this->putJson('/api/v1/settings/business-profile', [
            'business_name' => 'Unauthorized Change',
        ])->assertForbidden();
        $this->assertSame('Raj Silver Workshop', Setting::query()->where('key', 'business_name')->value('value'));
    }

    public function test_user_preferences_are_private_and_validated(): void
    {
        $first = $this->userWithPermissions([]);
        $second = $this->userWithPermissions([]);

        Sanctum::actingAs($first);
        $this->getJson('/api/v1/settings/preferences')
            ->assertOk()
            ->assertJsonPath('data.theme_mode', 'system')
            ->assertJsonPath('data.compact_mode', false);
        $this->putJson('/api/v1/settings/preferences', [
            'theme_mode' => 'dark',
            'compact_mode' => true,
        ])->assertOk()
            ->assertJsonPath('data.theme_mode', 'dark')
            ->assertJsonPath('data.compact_mode', true);
        $this->putJson('/api/v1/settings/preferences', [
            'theme_mode' => 'sepia',
            'compact_mode' => true,
        ])->assertUnprocessable();

        Sanctum::actingAs($second);
        $this->getJson('/api/v1/settings/preferences')
            ->assertOk()
            ->assertJsonPath('data.theme_mode', 'system')
            ->assertJsonPath('data.compact_mode', false);
        $this->assertDatabaseHas('user_preferences', [
            'user_id' => $first->id,
            'theme_mode' => 'dark',
            'compact_mode' => true,
        ]);
        $this->assertSame(1, UserPreference::query()->count());
    }

    /** @param list<string> $permissionSlugs */
    private function userWithPermissions(array $permissionSlugs): User
    {
        $user = User::query()->create([
            'name' => 'Settings User',
            'email' => fake()->unique()->safeEmail(),
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $role = Role::query()->create(['name' => 'Settings Role '.uniqid(), 'slug' => 'settings-'.uniqid()]);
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
