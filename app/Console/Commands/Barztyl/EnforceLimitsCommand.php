<?php
declare(strict_types=1);
namespace Pterodactyl\Console\Commands\Barztyl;
use Illuminate\Console\Command;
use Pterodactyl\Models\Server;
class EnforceLimitsCommand extends Command
{
    protected $signature = 'barztyl:enforce-limits';
    protected $description = 'Suspend servers exceeding Barztyl admin resource limits';
    public function handle(): int
    {
        $limits = config('barztyl.appearance', []);
        $count = 0;
        Server::query()->chunkById(100, function ($servers) use ($limits, &$count) {
            foreach ($servers as $server) {
                $over = (($limits['max_memory'] ?? 0) > 0 && $server->memory > $limits['max_memory'])
                    || (($limits['max_cpu'] ?? 0) > 0 && $server->cpu > $limits['max_cpu'])
                    || (($limits['max_disk'] ?? 0) > 0 && $server->disk > $limits['max_disk']);
                if ($over && $server->status !== Server::STATUS_SUSPENDED) {
                    $server->forceFill(['status'=>Server::STATUS_SUSPENDED])->save();
                    $count++;
                }
            }
        });
        $this->info("Suspended {$count} server(s) over Barztyl limits.");
        return self::SUCCESS;
    }
}
