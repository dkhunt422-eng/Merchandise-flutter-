<?php

namespace App\Services;

use App\Models\Setting;
use App\Models\User;
use App\Models\UserPreference;
use Illuminate\Support\Facades\DB;

class SettingsService
{
    private const PROFILE_DEFAULTS = [
        'business_name' => 'Raj Silver Industries',
        'legal_name' => null,
        'email' => null,
        'phone' => null,
        'tax_id' => null,
        'address' => null,
        'city' => null,
        'state' => null,
        'postal_code' => null,
        'country' => 'India',
    ];

    public function businessProfile(): array
    {
        $stored = Setting::query()
            ->whereIn('key', array_keys(self::PROFILE_DEFAULTS))
            ->pluck('value', 'key')
            ->all();

        return array_replace(self::PROFILE_DEFAULTS, $stored);
    }

    public function updateBusinessProfile(User $actor, array $attributes): array
    {
        DB::transaction(function () use ($actor, $attributes): void {
            foreach ($attributes as $key => $value) {
                Setting::query()->updateOrCreate(
                    ['key' => $key],
                    ['value' => $value, 'updated_by' => $actor->getKey()],
                );
            }
        });

        return $this->businessProfile();
    }

    public function preferences(User $user): array
    {
        $preferences = UserPreference::query()->where('user_id', $user->getKey())->first();

        return [
            'theme_mode' => $preferences?->theme_mode ?? 'system',
            'compact_mode' => $preferences?->compact_mode ?? false,
        ];
    }

    public function updatePreferences(User $user, array $attributes): array
    {
        $preferences = UserPreference::query()->updateOrCreate(
            ['user_id' => $user->getKey()],
            $attributes,
        );

        return [
            'theme_mode' => $preferences->theme_mode,
            'compact_mode' => $preferences->compact_mode,
        ];
    }
}
