<?php

declare(strict_types=1);

return [
    'limits' => [
        'max_memory' => (int) env('BARZTYL_MAX_MEMORY', 0),
        'max_cpu' => (int) env('BARZTYL_MAX_CPU', 0),
        'max_disk' => (int) env('BARZTYL_MAX_DISK', 0),
    ],
    'store' => [
        'enabled' => env('BARZTYL_STORE_ENABLED', false),
        'buatqris_account_id' => env('BUATQRIS_ACCOUNT_ID', ''),
        'buatqris_secret' => env('BUATQRIS_SECRET_TOKEN', ''),
        'qris_pw_api_key' => env('QRIS_PW_API_KEY', ''),
        'smtp_email' => env('BARZTYL_SMTP_EMAIL', ''),
        'smtp_app_password' => env('BARZTYL_SMTP_APP_PASSWORD', ''),
        'plans' => [
            'trial' => ['label'=>'Trial 3GB / 7 hari','memory'=>3072,'price'=>0,'days'=>7],
            '1gb' => ['label'=>'1GB / 30 hari','memory'=>1024,'price'=>5000,'days'=>30],
            '2gb' => ['label'=>'2GB / 30 hari','memory'=>2048,'price'=>10000,'days'=>30],
            '4gb' => ['label'=>'4GB / 30 hari','memory'=>4096,'price'=>20000,'days'=>30],
            '10gb' => ['label'=>'10GB / 30 hari','memory'=>10240,'price'=>50000,'days'=>30],
            'unlimited' => ['label'=>'Unlimited / 30 hari','memory'=>0,'price'=>100000,'days'=>30],
        ],
    ],
    'appearance' => [
        'background_url' => '/images/barztyl-anime-background.webp',
        'hero_image_url' => '/images/barztyl-anime-background.webp',
        'splash_video_url' => '/videos/barztyl-splash.mp4',
        'welcome_title' => 'Welcome to Barztyl',
        'welcome_text' => 'Your servers, community, and control room in one archive.',
        'announcement' => '',
        'accent_color' => '#2563eb',
        'footer_text' => 'BARZTYL — BUILT WITH CURIOSITY',
        'chat_enabled' => true,
        'max_memory' => 0,
        'max_cpu' => 0,
        'max_disk' => 0,
        'store_enabled' => false,
    ],
];
