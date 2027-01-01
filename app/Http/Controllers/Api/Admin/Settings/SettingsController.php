<?php

declare(strict_types=1);

namespace Pterodactyl\Http\Controllers\Api\Admin\Settings;

use Illuminate\Http\JsonResponse;
use Knuckles\Scribe\Attributes\Endpoint;
use Knuckles\Scribe\Attributes\Group;
use Knuckles\Scribe\Attributes\Response as ScribeResponse;
use Knuckles\Scribe\Attributes\Subgroup;
use Pterodactyl\Actions\Settings\ReplaceBrandLogo;
use Pterodactyl\Http\Controllers\Api\Admin\AdminApiController;
use Pterodactyl\Http\Requests\Api\Admin\Settings\GetSettingsRequest;

#[Group('Admin API', 'Root administrator endpoints for managing panel configuration and resources.')]
#[Subgroup('Settings', 'View and update global panel settings.')]
class SettingsController extends AdminApiController
{
    private const array SETTINGS_EXAMPLE = [
        'general' => [
            'app:name' => 'Pterodactyl',
            'app:logo' => null,
            'pterodactyl:auth:2fa_required' => 0,
            'pterodactyl:client_features:avatars:enabled' => false,
            'app:locale' => 'en',
            'barztyl:appearance:background_url' => '/images/barztyl-anime-background.webp',
            'barztyl:appearance:hero_image_url' => '/images/barztyl-anime-background.webp',
            'barztyl:appearance:splash_video_url' => '/videos/barztyl-splash.mp4',
            'barztyl:appearance:welcome_title' => 'Welcome to Barztyl',
            'barztyl:appearance:welcome_text' => 'Your servers, community, and control room in one archive.',
            'barztyl:appearance:announcement' => '',
            'barztyl:appearance:accent_color' => '#2563eb',
            'barztyl:appearance:footer_text' => 'BARZTYL — BUILT WITH CURIOSITY',
            'barztyl:appearance:chat_enabled' => true,
        ],
        'mail' => [
            'mail:default' => 'smtp',
            'mail:mailers:smtp:host' => 'mail.example.com',
            'mail:mailers:smtp:port' => 587,
            'mail:mailers:smtp:encryption' => 'tls',
            'mail:mailers:smtp:username' => 'panel@example.com',
            'mail:mailers:smtp:password' => '',
            'mail:from:address' => 'panel@example.com',
            'mail:from:name' => 'Pterodactyl',
        ],
        'advanced' => [
            'recaptcha:enabled' => false,
            'recaptcha:secret_key' => '',
            'recaptcha:website_key' => 'website',
            'pterodactyl:guzzle:timeout' => 15,
            'pterodactyl:guzzle:connect_timeout' => 5,
            'pterodactyl:client_features:allocations:enabled' => false,
            'pterodactyl:client_features:allocations:range_start' => null,
            'pterodactyl:client_features:allocations:range_end' => null,
        ],
        'meta' => [
            'load_environment_only' => false,
            'show_recaptcha_warning' => false,
        ],
    ];

    /**
     * Return current panel settings.
     */
    #[Endpoint('Get settings', 'Returns current general, mail, advanced, and metadata settings.')]
    #[ScribeResponse(self::SETTINGS_EXAMPLE, description: 'Settings returned.')]
    public function index(GetSettingsRequest $request): JsonResponse
    {
        return new JsonResponse([
            'general' => [
                'app:name' => config('app.name'),
                'app:logo' => ReplaceBrandLogo::url(),
                'pterodactyl:auth:2fa_required' => config('pterodactyl.auth.2fa_required'),
                'pterodactyl:client_features:avatars:enabled' => config('pterodactyl.client_features.avatars.enabled'),
                'app:locale' => config('app.locale'),
                'barztyl:appearance:background_url' => config('barztyl.appearance.background_url'),
                'barztyl:appearance:hero_image_url' => config('barztyl.appearance.hero_image_url'),
                'barztyl:appearance:splash_video_url' => config('barztyl.appearance.splash_video_url'),
                'barztyl:appearance:welcome_title' => config('barztyl.appearance.welcome_title'),
                'barztyl:appearance:welcome_text' => config('barztyl.appearance.welcome_text'),
                'barztyl:appearance:announcement' => config('barztyl.appearance.announcement'),
                'barztyl:appearance:accent_color' => config('barztyl.appearance.accent_color'),
                'barztyl:appearance:footer_text' => config('barztyl.appearance.footer_text'),
                'barztyl:appearance:chat_enabled' => config('barztyl.appearance.chat_enabled'),
            ],
            'mail' => [
                'mail:default' => config('mail.default'),
                'mail:mailers:smtp:host' => config('mail.mailers.smtp.host'),
                'mail:mailers:smtp:port' => config('mail.mailers.smtp.port'),
                'mail:mailers:smtp:encryption' => config('mail.mailers.smtp.encryption'),
                'mail:mailers:smtp:username' => config('mail.mailers.smtp.username'),
                // Never return the SMTP password to the client.
                'mail:mailers:smtp:password' => '',
                'mail:from:address' => config('mail.from.address'),
                'mail:from:name' => config('mail.from.name'),
            ],
            'advanced' => [
                'recaptcha:enabled' => config('recaptcha.enabled'),
                'recaptcha:secret_key' => '',
                'recaptcha:website_key' => config('recaptcha.website_key'),
                'pterodactyl:guzzle:timeout' => config('pterodactyl.guzzle.timeout'),
                'pterodactyl:guzzle:connect_timeout' => config('pterodactyl.guzzle.connect_timeout'),
                'pterodactyl:client_features:allocations:enabled' => config('pterodactyl.client_features.allocations.enabled'),
                'pterodactyl:client_features:allocations:range_start' => config('pterodactyl.client_features.allocations.range_start'),
                'pterodactyl:client_features:allocations:range_end' => config('pterodactyl.client_features.allocations.range_end'),
            ],
            'meta' => [
                'load_environment_only' => config('pterodactyl.load_environment_only'),
                'show_recaptcha_warning' => config('recaptcha._shipped_secret_key') === config('recaptcha.secret_key')
                    || config('recaptcha._shipped_website_key') === config('recaptcha.website_key'),
            ],
        ]);
    }
}
