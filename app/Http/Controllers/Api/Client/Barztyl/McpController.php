<?php
declare(strict_types=1);
namespace Pterodactyl\Http\Controllers\Api\Client\Barztyl;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Pterodactyl\Http\Controllers\Controller;
use Pterodactyl\Models\Server;
class McpController extends Controller
{
    public function __invoke(Request $request): JsonResponse
    {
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
