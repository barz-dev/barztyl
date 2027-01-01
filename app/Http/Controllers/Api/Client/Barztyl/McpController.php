<?php
declare(strict_types=1);
namespace Pterodactyl\Http\Controllers\Api\Client\Barztyl;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Pterodactyl\Http\Controllers\Controller;
use Illuminate\Support\Facades\Cache;
use Pterodactyl\Models\ApiKey;
use Pterodactyl\Models\Server;
use Pterodactyl\Models\User;
class McpController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
        $user = $this->resolveUser($request);
        if (!$user) return response()->json(['jsonrpc'=>'2.0','id'=>$request->input('id'),'error'=>['code'=>-32001,'message'=>'Unauthorized']], 401)->header('WWW-Authenticate', 'Bearer resource_metadata="' . $request->getSchemeAndHttpHost() . '/.well-known/oauth-protected-resource"');
        $request->setUserResolver(fn () => $user);
        $method = $request->input('method');
        $id = $request->input('id');
        $result = match ($method) {
            'initialize' => ['protocolVersion'=>'2024-11-05','capabilities'=>['tools'=>new \stdClass],'serverInfo'=>['name'=>'barztyl','version'=>'1.0.0']],
            'tools/list' => ['tools'=>[
                ['name'=>'list_my_servers','description'=>'List servers owned by the authenticated user','inputSchema'=>['type'=>'object','properties'=>new \stdClass]],
                ['name'=>'leaderboard','description'=>'Top servers by RAM, CPU and disk allocation','inputSchema'=>['type'=>'object','properties'=>new \stdClass]],
            ]],
            'tools/call' => $this->call($request),
            default => null,
        };
        if ($result === null) return response()->json(['jsonrpc'=>'2.0','id'=>$id,'error'=>['code'=>-32601,'message'=>'Method not found']]);
        return response()->json(['jsonrpc'=>'2.0','id'=>$id,'result'=>$result]);
    }
    private function resolveUser(Request $request): ?User
    {
        if ($request->user()) return $request->user();
        $token = $request->bearerToken();
        if (!$token) return null;
        $userId = Cache::get('mcp-token:' . hash('sha256', $token));
        if ($userId) return User::query()->find($userId);
        $key = ApiKey::findToken($token);
        return $key?->user;
    }
    private function call(Request $request): array
    {
        $name = $request->input('params.name');
        $user = $request->user();
        $data = match ($name) {
            'list_my_servers' => Server::query()->where('owner_id',$user->id)->get(['id','name','memory','cpu','disk','status'])->toArray(),
            'leaderboard' => Server::query()->orderByDesc('memory')->limit(100)->get(['name','memory','cpu','disk'])->toArray(),
            default => ['error'=>'Unknown tool'],
        };
        return ['content'=>[['type'=>'text','text'=>json_encode($data)]]];
    }
}
