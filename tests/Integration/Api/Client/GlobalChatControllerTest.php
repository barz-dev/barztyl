<?php

declare(strict_types=1);

namespace Pterodactyl\Tests\Integration\Api\Client;

use Pterodactyl\Models\GlobalChatMessage;
use Pterodactyl\Models\User;
use Pterodactyl\Tests\Integration\Api\ClientApiIntegrationTestCase;

class GlobalChatControllerTest extends ClientApiIntegrationTestCase
{
    public function test_user_can_post_and_read_global_chat(): void
    {
        $user = User::factory()->create();

        $this->actingAs($user)
            ->postJson('/api/client/global-chat', ['body' => 'hello @admin https://example.com'])
            ->assertCreated()
            ->assertJsonPath('data.body', 'hello @admin https://example.com')
            ->assertJsonPath('data.author.username', $user->username);

        $this->actingAs($user)
            ->getJson('/api/client/global-chat')
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }

    public function test_expired_messages_are_hidden(): void
    {
        $user = User::factory()->create();
        GlobalChatMessage::query()->create([
            'user_id' => $user->id,
            'body' => 'old',
            'expires_at' => now()->subMinute(),
        ]);

        $this->actingAs($user)
            ->getJson('/api/client/global-chat')
            ->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
