<?php
declare(strict_types=1);
namespace Pterodactyl\Http\Controllers\Api\Client\Barztyl;
use Illuminate\Http\JsonResponse;
use Pterodactyl\Http\Controllers\Controller;
use Pterodactyl\Models\Server;
class LeaderboardController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $servers = Server::query()->with('user:id,username')->orderByDesc('memory')->limit(100)->get();
        $map = fn ($s) => ['id'=>$s->id,'name'=>$s->name,'owner'=>$s->user?->username,'memory'=>(int)$s->memory,'cpu'=>(int)$s->cpu,'disk'=>(int)$s->disk,'status'=>$s->status];
        return response()->json(['data'=>[
            'ram'=>$servers->sortByDesc('memory')->values()->map($map),
            'cpu'=>$servers->sortByDesc('cpu')->values()->map($map),
            'disk'=>$servers->sortByDesc('disk')->values()->map($map),
            'limits'=>config('barztyl.appearance'),
        ]]);
    }
}
