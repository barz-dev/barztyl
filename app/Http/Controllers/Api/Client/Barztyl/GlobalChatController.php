<?php

declare(strict_types=1);

namespace Pterodactyl\Http\Controllers\Api\Client\Barztyl;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Pterodactyl\Http\Controllers\Api\Client\ClientApiController;
use Pterodactyl\Models\GlobalChatMessage;
use Pterodactyl\Models\User;

class GlobalChatController extends ClientApiController
{
    public function index(Request $request): JsonResponse
    {
        $this->pruneExpired();

        $messages = GlobalChatMessage::query()
            ->active()
            ->with('user')
            ->latest('id')
            ->limit(100)
            ->get()
            ->reverse()
            ->values()
            ->map(fn (GlobalChatMessage $message): array => $this->payload($message, $request->user()));

        return new JsonResponse([
            'data' => $messages,
            'meta' => [
                'retention_hours' => GlobalChatMessage::RETENTION_HOURS,
                'server_time' => now()->toIso8601String(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        abort_unless(config('barztyl.appearance.chat_enabled', true), Response::HTTP_FORBIDDEN, 'Global chat is disabled.');

        $validated = $request->validate([
            'body' => ['required', 'string', 'min:1', 'max:1000'],
        ]);

        $message = GlobalChatMessage::query()->create([
            'user_id' => $request->user()->id,
            'body' => trim($validated['body']),
            'expires_at' => now()->addHours(GlobalChatMessage::RETENTION_HOURS),
        ]);
        $message->load('user');

        return new JsonResponse(['data' => $this->payload($message, $request->user())], Response::HTTP_CREATED);
    }

    public function destroy(Request $request, GlobalChatMessage $message): JsonResponse
    {
        $user = $request->user();
        abort_unless($user->root_admin || $message->user_id === $user->id, Response::HTTP_FORBIDDEN);

        $message->delete();

        return new JsonResponse([], Response::HTTP_NO_CONTENT);
    }

    private function pruneExpired(): void
    {
        GlobalChatMessage::query()->where('expires_at', '<=', now())->delete();
    }

    private function payload(GlobalChatMessage $message, User $viewer): array
    {
        $author = $message->user;
        $isOwner = $author->id === User::query()->min('id');

        return [
            'id' => $message->id,
            'body' => $message->body,
            'created_at' => $message->created_at?->toIso8601String(),
            'expires_at' => $message->expires_at?->toIso8601String(),
            'can_delete' => $viewer->root_admin || $viewer->id === $author->id,
            'author' => [
                'uuid' => $author->uuid,
                'username' => $author->username,
                'name' => $author->name,
                'avatar' => $author->avatar_url,
                'role' => $isOwner ? 'owner' : ($author->root_admin ? 'admin' : 'user'),
                'root_admin' => (bool) $author->root_admin,
            ],
        ];
    }
}
