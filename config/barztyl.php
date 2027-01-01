<?php

declare(strict_types=1);

return [
    'limits' => [
        'max_memory' => (int) env('BARZTYL_MAX_MEMORY', 0),
        'max_cpu' => (int) env('BARZTYL_MAX_CPU', 0),
        'max_disk' => (int) env('BARZTYL_MAX_DISK', 0),
    ],
    'appearance' => [
        'background_url' => '/images/barztyl-anime-background.webp',
        'hero_image_url' => '/images/barztyl-anime-background.webp',
        'welcome_title' => 'Welcome to Barztyl',
        'welcome_text' => 'Your servers, community, and control room in one archive.',
        'announcement' => '',
        'accent_color' => '#2563eb',
        'footer_text' => 'BARZTYL — BUILT WITH CURIOSITY',
        'chat_enabled' => true,
        'max_memory' => 0,
        'max_cpu' => 0,
        'max_disk' => 0,
    ],
];
