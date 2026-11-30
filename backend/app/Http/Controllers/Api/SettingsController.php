<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Settings\BusinessProfileRequest;
use App\Http\Requests\Settings\UserPreferencesRequest;
use App\Services\SettingsService;
use Illuminate\Http\Request;

class SettingsController extends Controller
{
    public function __construct(private readonly SettingsService $settings)
    {
    }

    public function businessProfile(): array
    {
        return ['data' => $this->settings->businessProfile()];
    }

    public function updateBusinessProfile(BusinessProfileRequest $request): array
    {
        return ['data' => $this->settings->updateBusinessProfile(
            $request->user(),
            $request->validated(),
        )];
    }

    public function preferences(Request $request): array
    {
        return ['data' => $this->settings->preferences($request->user())];
    }

    public function updatePreferences(UserPreferencesRequest $request): array
    {
        return ['data' => $this->settings->updatePreferences(
            $request->user(),
            $request->validated(),
        )];
    }
}
