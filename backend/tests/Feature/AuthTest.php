<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    public function test_a_user_can_login_and_fetch_their_account(): void
    {
        $user = User::query()->create([
            'name' => 'Inventory Admin',
            'email' => 'admin@example.test',
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);

        $login = $this->postJson('/api/v1/login', [
            'email' => 'admin@example.test',
            'password' => 'correct horse battery staple',
            'device_name' => 'test device',
        ]);

        $login->assertOk()
            ->assertJsonPath('data.user.email', $user->email)
            ->assertJsonStructure(['data' => ['token', 'user' => ['roles', 'permissions']]]);

        $token = $login->json('data.token');
        $this->withToken($token)->getJson('/api/v1/me')->assertOk()
            ->assertJsonPath('data.id', $user->id);

        $this->withToken($token)->postJson('/api/v1/logout')->assertOk();
        $this->assertDatabaseCount('personal_access_tokens', 0);
        Auth::forgetGuards();
        $this->withToken($token)->getJson('/api/v1/me')->assertUnauthorized();
    }

    public function test_invalid_and_inactive_credentials_are_rejected(): void
    {
        User::query()->create([
            'name' => 'Disabled User',
            'email' => 'disabled@example.test',
            'password' => 'correct horse battery staple',
            'is_active' => false,
        ]);

        $payload = [
            'email' => 'disabled@example.test',
            'password' => 'correct horse battery staple',
            'device_name' => 'test device',
        ];

        $this->postJson('/api/v1/login', $payload)->assertUnauthorized();
        $this->postJson('/api/v1/login', [...$payload, 'password' => 'wrong password'])->assertUnauthorized();
    }

    public function test_a_signed_in_user_can_change_password_and_other_sessions_are_revoked(): void
    {
        $user = User::query()->create([
            'name' => 'Password User',
            'email' => 'password@example.test',
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        $currentToken = $user->createToken('current device');
        $user->createToken('other device');
        $this->withToken($currentToken->plainTextToken)->postJson('/api/v1/change-password', [
            'current_password' => 'correct horse battery staple',
            'password' => 'an even stronger new password',
            'password_confirmation' => 'an even stronger new password',
        ])->assertOk();

        $this->assertTrue(Hash::check('an even stronger new password', $user->fresh()->password));
        $this->assertDatabaseHas('personal_access_tokens', ['id' => $currentToken->accessToken->id]);
        $this->assertDatabaseCount('personal_access_tokens', 1);
    }

    public function test_password_change_requires_the_current_password_and_a_confirmed_long_password(): void
    {
        $user = User::query()->create([
            'name' => 'Password User',
            'email' => 'password-validation@example.test',
            'password' => 'correct horse battery staple',
            'is_active' => true,
        ]);
        Sanctum::actingAs($user);

        $this->postJson('/api/v1/change-password', [
            'current_password' => 'incorrect password',
            'password' => 'a short password',
            'password_confirmation' => 'different password',
        ])->assertUnprocessable();
        $this->assertTrue(Hash::check('correct horse battery staple', $user->fresh()->password));
    }

    public function test_a_reset_link_opens_a_page_and_password_reset_revokes_sessions(): void
    {
        $user = User::query()->create([
            'name' => 'Reset User',
            'email' => 'reset@example.test',
            'password' => 'old password value',
            'is_active' => true,
        ]);
        $token = Password::createToken($user);
        $user->createToken('signed-in-device');

        $this->get('/password/reset/'.urlencode($token).'?email='.urlencode($user->email))
            ->assertOk()
            ->assertSee('Choose a new password');

        $this->postJson('/api/v1/reset-password', [
            'token' => $token,
            'email' => $user->email,
            'password' => 'a much stronger new password',
            'password_confirmation' => 'a much stronger new password',
        ])->assertOk();

        $this->assertTrue(Hash::check('a much stronger new password', $user->fresh()->password));
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }
}
