<?php

declare(strict_types=1);

namespace Pterodactyl\Http\Requests\Api\Admin\Settings;

use Illuminate\Validation\Rule;
use Pterodactyl\Enum\Permissions;
use Pterodactyl\Http\Requests\Api\Admin\AdminApiRequest;
use Pterodactyl\Traits\Helpers\AvailableLanguages;

class UpdateGeneralSettingsRequest extends AdminApiRequest
{
    use AvailableLanguages;

    public function permissions(): array
    {
        return [Permissions::AdminSettingsUpdate];
    }

    /**
     * Validation rules for updating general settings.
     *
     * @return ValidationRules
     */
    public function rules(): array
    {
        return [
            'branding.name' => ['required', 'string', 'max:191'],
            'misc.required_2fa' => ['required', 'integer', 'in:0,1,2'],
            'misc.user_avatars_enabled' => ['required', 'in:true,false'],
            'default_locale' => ['required', 'string', Rule::in(array_keys($this->getAvailableLanguages()))],
            'appearance.background_url' => ['nullable', 'string', 'max:2048'],
            'appearance.hero_image_url' => ['nullable', 'string', 'max:2048'],
            'appearance.splash_video_url' => ['nullable', 'string', 'max:2048'],
            'appearance.welcome_title' => ['nullable', 'string', 'max:191'],
            'appearance.welcome_text' => ['nullable', 'string', 'max:1000'],
            'appearance.announcement' => ['nullable', 'string', 'max:1000'],
            'appearance.accent_color' => ['nullable', 'string', 'regex:/^#[0-9a-fA-F]{6}$/'],
            'appearance.footer_text' => ['nullable', 'string', 'max:191'],
            'appearance.chat_enabled' => ['nullable', 'in:true,false'],
            'appearance.max_memory' => ['nullable','integer','min:0'],
            'appearance.max_cpu' => ['nullable','integer','min:0'],
            'appearance.max_disk' => ['nullable','integer','min:0'],
            'appearance.store_enabled' => ['nullable','in:true,false'],
        ];
    }

    /** Rename fields to be more clear in error messages. */
    public function attributes(): array
    {
        return [
            'branding.name' => 'Company Name',
            'misc.required_2fa' => 'Require 2-Factor Authentication',
            'misc.user_avatars_enabled' => 'User Avatars',
            'default_locale' => 'Default Language',
        ];
    }

    /**
     * Map input keys onto the colon-namespaced settings storage keys.
     *
     * @param  list<string>|null  $only
     * @return GeneralSettingsData
     */
    public function normalize(?array $only = null): array
    {
        return [
            'app:name' => $this->string('branding.name')->toString(),
            'pterodactyl:auth:2fa_required' => $this->integer('misc.required_2fa'),
            'pterodactyl:client_features:avatars:enabled' => $this->string('misc.user_avatars_enabled')->toString(),
            'app:locale' => $this->string('default_locale')->toString(),
            'barztyl:appearance:background_url' => $this->string('appearance.background_url')->toString(),
            'barztyl:appearance:hero_image_url' => $this->string('appearance.hero_image_url')->toString(),
            'barztyl:appearance:splash_video_url' => $this->string('appearance.splash_video_url')->toString(),
            'barztyl:appearance:welcome_title' => $this->string('appearance.welcome_title')->toString(),
            'barztyl:appearance:welcome_text' => $this->string('appearance.welcome_text')->toString(),
            'barztyl:appearance:announcement' => $this->string('appearance.announcement')->toString(),
            'barztyl:appearance:accent_color' => $this->string('appearance.accent_color')->toString(),
            'barztyl:appearance:footer_text' => $this->string('appearance.footer_text')->toString(),
            'barztyl:appearance:chat_enabled' => $this->string('appearance.chat_enabled', 'true')->toString(),
            'barztyl:appearance:max_memory' => (string) $this->integer('appearance.max_memory', 0),
            'barztyl:appearance:max_cpu' => (string) $this->integer('appearance.max_cpu', 0),
            'barztyl:appearance:max_disk' => (string) $this->integer('appearance.max_disk', 0),
            'barztyl:appearance:store_enabled' => $this->string('appearance.store_enabled', 'false')->toString(),
        ];
    }
}
