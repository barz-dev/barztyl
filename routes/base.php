<?php

declare(strict_types=1);

use Illuminate\Support\Facades\Route;
use Pterodactyl\Http\Controllers\Base\ExtensionFileController;
use Pterodactyl\Http\Controllers\Base\IndexController;
use Pterodactyl\Http\Controllers\Api\Client\Barztyl\McpController;
use Pterodactyl\Http\Controllers\Barztyl\McpOAuthController;
use Pterodactyl\Http\Controllers\Base\LocaleController;
use Pterodactyl\Http\Middleware\RequireTwoFactorAuthentication;
use Pterodactyl\Services\Extensions\ExtensionSettingFiles;

Route::get('/.well-known/oauth-protected-resource', [McpOAuthController::class, 'protectedResource'])->withoutMiddleware(['auth', 'auth.session', RequireTwoFactorAuthentication::class]);
Route::get('/.well-known/oauth-protected-resource/mcp', [McpOAuthController::class, 'protectedResource'])->withoutMiddleware(['auth', 'auth.session', RequireTwoFactorAuthentication::class]);
Route::get('/.well-known/oauth-authorization-server', [McpOAuthController::class, 'authorizationServer'])->withoutMiddleware(['auth', 'auth.session', RequireTwoFactorAuthentication::class]);
Route::post('/oauth/register', [McpOAuthController::class, 'register'])->withoutMiddleware(['auth', 'auth.session', RequireTwoFactorAuthentication::class]);
Route::post('/oauth/token', [McpOAuthController::class, 'token'])->withoutMiddleware(['auth', 'auth.session', RequireTwoFactorAuthentication::class]);
Route::get('/oauth/authorize', [McpOAuthController::class, 'authorize'])->middleware('auth');
Route::post('/oauth/authorize', [McpOAuthController::class, 'approve'])->middleware('auth');
Route::post('/mcp', McpController::class)->withoutMiddleware(['auth', 'auth.session', RequireTwoFactorAuthentication::class]);
Route::get('/', [IndexController::class, 'index'])->name('index')->fallback();
Route::get('/account', [IndexController::class, 'index'])
    ->withoutMiddleware(RequireTwoFactorAuthentication::class)
    ->name('account');

Route::get('/locales/locale.json', LocaleController::class)
    ->withoutMiddleware(['auth', RequireTwoFactorAuthentication::class])
    ->where('namespace', '.*');

// Files uploaded through extension `file` settings. Public and stateless: no
// session, no cookies, so the immutable cache headers are safe behind a proxy.
Route::get('/'.ExtensionSettingFiles::ROUTE_PREFIX.'/{extension}/{file}', ExtensionFileController::class)
    ->withoutMiddleware(['web', 'auth.session', RequireTwoFactorAuthentication::class])
    ->where('extension', '[a-z][a-z0-9-]{0,47}')
    ->where('file', '[a-f0-9]{40}\.[a-z0-9]{2,5}')
    ->name('extensions.files');

// The SPA catch-all is a fallback so that routes registered after it - an extension's
// /extensions/<id> and claimed root path routes - are matched first.
Route::get('/{react}', [IndexController::class, 'index'])
    ->where('react', '^(?!(\/)?(api|auth|daemon)).+')
    ->fallback();
