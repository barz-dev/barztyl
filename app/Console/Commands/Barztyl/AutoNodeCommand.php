<?php
declare(strict_types=1);
namespace Pterodactyl\Console\Commands\Barztyl;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Str;
use Pterodactyl\Models\Allocation;
use Pterodactyl\Models\Location;
use Pterodactyl\Models\Node;

class AutoNodeCommand extends Command
{
    protected $signature = 'barztyl:auto-node {--fqdn=} {--allocation-ip=} {--scheme=http} {--behind-proxy} {--write-config=/etc/pterodactyl/config.yml}';
    protected $description = 'Create/update the default Barz Tampan location, node, allocations and Wings config';

    public function handle(): int
    {
        $fqdn = trim((string) $this->option('fqdn'));
        if ($fqdn === '') {
            $fqdn = (string) parse_url((string) config('app.url'), PHP_URL_HOST);
        }
        if ($fqdn === '') {
            $this->error('FQDN panel tidak ditemukan.');
            return self::FAILURE;
        }
        $allocationIp = trim((string) $this->option('allocation-ip')) ?: $fqdn;
        $location = Location::query()->updateOrCreate(
            ['short' => 'barz tampan'],
            ['long' => 'barz tampan']
        );
        $node = Node::query()->where('name', 'barz tampan')->orWhere('fqdn', $fqdn)->first();
        $attributes = [
            'public' => true,
            'name' => 'barz tampan',
            'description' => 'Auto-configured by Barztyl installer',
            'location_id' => $location->id,
            'fqdn' => $fqdn,
            'scheme' => $this->option('scheme') === 'https' ? 'https' : 'http',
            'behind_proxy' => (bool) $this->option('behind-proxy'),
            // Huge but safely below signed 32-bit limits in the nodes table.
            'memory' => 2000000000,
            'memory_overallocate' => 0,
            'disk' => 2000000000,
            'disk_overallocate' => 0,
            'upload_size' => 1024,
            'daemonBase' => '/var/lib/pterodactyl/volumes',
            'daemonSFTP' => 2022,
            'daemonListen' => 8080,
            'maintenance_mode' => false,
        ];
        if (!$node) {
            $node = Node::query()->forceCreate($attributes + [
                'daemon_token' => Crypt::encrypt(Str::random(Node::DAEMON_TOKEN_LENGTH)),
                'daemon_token_id' => Str::random(Node::DAEMON_TOKEN_ID_LENGTH),
            ]);
        } else {
            $node->forceFill($attributes);
            if (!$node->daemon_token_id || !$node->daemon_token) {
                $node->daemon_token_id = Str::random(Node::DAEMON_TOKEN_ID_LENGTH);
                $node->daemon_token = Crypt::encrypt(Str::random(Node::DAEMON_TOKEN_LENGTH));
            }
            $node->save();
        }
        $now = now();
        $rows = [];
        for ($port = 25565; $port <= 25800; $port++) {
            $rows[] = [
                'node_id' => $node->id,
                'ip' => $allocationIp,
                'ip_alias' => 'barz',
                'port' => $port,
                'server_id' => null,
                'notes' => 'Auto allocation Barztyl',
                'created_at' => $now,
                'updated_at' => $now,
            ];
        }
        Allocation::query()->insertOrIgnore($rows);
        Allocation::query()->where('node_id', $node->id)->where('ip_alias', 'barz')->update(['ip' => $allocationIp]);
        $path = (string) $this->option('write-config');
        if ($path !== '') {
            $dir = dirname($path);
            if (!is_dir($dir)) mkdir($dir, 0755, true);
            $yaml = $node->getYamlConfiguration();
            // Panel and Wings are on the same machine: bypass public proxy/human-check.
            $yaml = preg_replace('/^remote:.*$/m', 'remote: http://127.0.0.1', $yaml);
            file_put_contents($path, $yaml);
            chmod($path, 0600);
        }
        $this->info("Location: barz tampan (#{$location->id})");
        $this->info("Node: barz tampan (#{$node->id}) {$node->scheme}://{$fqdn}:8080");
        $this->info('Allocations: ' . $allocationIp . ' alias barz ports 25565-25800');
        if ($path !== '') $this->info("Wings config written to {$path}");
        return self::SUCCESS;
    }
}
