<?php
declare(strict_types=1);
namespace Pterodactyl\Http\Controllers\Barztyl;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Str;
use Pterodactyl\Http\Controllers\Controller;

class McpOAuthController extends Controller
{
    public function protectedResource(Request $request): JsonResponse
    {
        return response()->json(['resource' => $request->getSchemeAndHttpHost() . '/mcp', 'authorization_servers' => [$request->getSchemeAndHttpHost()], 'bearer_methods_supported' => ['header'], 'scopes_supported' => ['mcp']]);
    }
    public function authorizationServer(Request $request): JsonResponse
    {
        $base = $request->getSchemeAndHttpHost();
        return response()->json(['issuer' => $base, 'authorization_endpoint' => $base . '/oauth/authorize', 'token_endpoint' => $base . '/oauth/token', 'registration_endpoint' => $base . '/oauth/register', 'response_types_supported' => ['code'], 'grant_types_supported' => ['authorization_code', 'refresh_token'], 'code_challenge_methods_supported' => ['S256'], 'token_endpoint_auth_methods_supported' => ['none'], 'scopes_supported' => ['mcp'], 'authorization_response_iss_parameter_supported' => true]);
    }
    public function register(Request $request): JsonResponse
    {
        $redirects = array_values(array_filter((array) $request->input('redirect_uris', []), fn ($u) => $this->allowedRedirect((string) $u)));
        if (!$redirects) return response()->json(['error' => 'invalid_redirect_uri'], 400);
        $id = 'barztyl-' . Str::random(32);
        Cache::put('mcp-client:' . $id, $redirects, now()->addYears(2));
        return response()->json(['client_id' => $id, 'redirect_uris' => $redirects, 'token_endpoint_auth_method' => 'none', 'grant_types' => ['authorization_code', 'refresh_token'], 'response_types' => ['code']], 201);
    }
    public function authorize(Request $request): Response|RedirectResponse
    {
        $data = $request->only(['client_id','redirect_uri','response_type','state','code_challenge','code_challenge_method','scope','resource']);
        if (($data['response_type'] ?? '') !== 'code' || empty($data['code_challenge']) || (($data['code_challenge_method'] ?? 'S256') !== 'S256') || !$this->allowedRedirect((string)($data['redirect_uri'] ?? ''))) {
            return response('Invalid OAuth request', 400);
        }
        $client = (string)($data['client_id'] ?? '');
        $known = Cache::get('mcp-client:' . $client);
        if ($known && !in_array($data['redirect_uri'], $known, true)) return response('Redirect URI mismatch', 400);
        $fields = '';
        foreach ($data as $k => $v) $fields .= '<input type="hidden" name="'.e($k).'" value="'.e((string)$v).'">';
        $user = e($request->user()->username);
        $html = '<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1"><title>Allow Access — Barztyl</title><body style="margin:0;background:#f4f3ed;color:#141414;font-family:ui-monospace,monospace;display:grid;place-items:center;min-height:100vh"><main style="width:min(440px,90vw);border:2px solid #141414;background:#fbfaf6;padding:32px"><img src="/images/barztyl-chibi.svg" width="96" alt="Barztyl"><p style="letter-spacing:.25em;font-size:12px">BARZTYL MCP</p><h1>Allow Access_</h1><p>AI meminta akses MCP sebagai <b>'.$user.'</b>. AI hanya bisa melihat server milikmu dan leaderboard.</p><form method="post" action="/oauth/authorize">'.csrf_field().$fields.'<button name="decision" value="allow" style="width:100%;padding:14px;background:#141414;color:#f4f3ed;border:0;font-weight:900;cursor:pointer">Allow Access</button><button name="decision" value="deny" style="width:100%;padding:14px;margin-top:10px;background:transparent;border:2px solid #141414;font-weight:900;cursor:pointer">Deny</button></form></main></body>';
        return response($html);
    }
    public function approve(Request $request): RedirectResponse
    {
        $redirect = (string)$request->input('redirect_uri');
        if (!$this->allowedRedirect($redirect)) abort(400);
        $params = ['state' => $request->input('state'), 'iss' => $request->getSchemeAndHttpHost()];
        if ($request->input('decision') !== 'allow') {
            return redirect($redirect . '?' . http_build_query(array_filter($params + ['error' => 'access_denied'])));
        }
        $code = Str::random(64);
        Cache::put('mcp-code:' . hash('sha256', $code), ['user_id' => $request->user()->id, 'client_id' => $request->input('client_id'), 'redirect_uri' => $redirect, 'challenge' => $request->input('code_challenge')], now()->addMinutes(10));
        return redirect($redirect . '?' . http_build_query(array_filter($params + ['code' => $code])));
    }
    public function token(Request $request): JsonResponse
    {
        if ($request->input('grant_type') === 'refresh_token') {
            $key = 'mcp-refresh:' . hash('sha256', (string)$request->input('refresh_token'));
            $userId = Cache::pull($key);
            if (!$userId) return response()->json(['error' => 'invalid_grant'], 400);
            return $this->issue((int)$userId);
        }
        $key = 'mcp-code:' . hash('sha256', (string)$request->input('code'));
        $data = Cache::pull($key);
        $verifier = (string)$request->input('code_verifier');
        $challenge = rtrim(strtr(base64_encode(hash('sha256', $verifier, true)), '+/', '-_'), '=');
        if (!$data || !hash_equals((string)$data['challenge'], $challenge) || $data['redirect_uri'] !== $request->input('redirect_uri')) {
            return response()->json(['error' => 'invalid_grant'], 400);
        }
        return $this->issue((int)$data['user_id']);
    }
    private function issue(int $userId): JsonResponse
    {
        $access = Str::random(64); $refresh = Str::random(64);
        Cache::put('mcp-token:' . hash('sha256', $access), $userId, now()->addDays(30));
        Cache::put('mcp-refresh:' . hash('sha256', $refresh), $userId, now()->addDays(90));
        return response()->json(['access_token' => $access, 'token_type' => 'Bearer', 'expires_in' => 2592000, 'refresh_token' => $refresh, 'scope' => 'mcp']);
    }
    private function allowedRedirect(string $url): bool
    {
        $host = parse_url($url, PHP_URL_HOST); $scheme = parse_url($url, PHP_URL_SCHEME);
        return ($scheme === 'https' && in_array($host, ['chatgpt.com','claude.ai','claude.com'], true))
            || ($scheme === 'http' && in_array($host, ['localhost','127.0.0.1'], true));
    }
}
