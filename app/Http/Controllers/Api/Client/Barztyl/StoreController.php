<?php declare(strict_types=1); namespace Pterodactyl\Http\Controllers\Api\Client\Barztyl;
use Illuminate\Http\Request; use Illuminate\Support\Facades\Http; use Illuminate\Support\Str;
use Pterodactyl\Http\Controllers\Controller; use Pterodactyl\Models\StoreOrder;
class StoreController extends Controller {
 public function config(){ $c=config('barztyl.store'); return response()->json(['data'=>['enabled'=>(bool)($c['enabled']||config('barztyl.appearance.store_enabled')),'plans'=>$c['plans']]]); }
 public function store(Request $r){
  abort_unless((config('barztyl.store.enabled') || config('barztyl.appearance.store_enabled')),403,'Store is disabled.');
  $d=$r->validate(['username'=>'required|string|min:3|max:64','email'=>'required|email:rfc','server_name'=>'required|string|max:80','plan'=>'required|string','password'=>'required|string|min:8']);
  abort_unless(str_ends_with(strtolower($d['email']),'@gmail.com'),422,'Email must be a real gmail.com address.');
  $plans=config('barztyl.store.plans'); abort_unless(isset($plans[$d['plan']]),422,'Invalid plan.');
  $plan=$plans[$d['plan']];
  if($d['plan']==='trial' && StoreOrder::where('ip',$r->ip())->where('plan','trial')->exists()) abort(429,'Trial already used from this IP.');
  $order=StoreOrder::create(['reference'=>'BARZ-'.strtoupper(Str::random(10)),'username'=>$d['username'],'email'=>$d['email'],'server_name'=>$d['server_name'],'plan'=>$d['plan'],'memory'=>$plan['memory'],'amount'=>$plan['price'],'status'=>$plan['price']===0?'paid':'pending','ip'=>$r->ip(),'expires_at'=>now()->addMinutes(15),'paid_at'=>$plan['price']===0?now():null,'server_expires_at'=>now()->addDays($plan['days'])]);
  if($plan['price']>0 && config('barztyl.store.buatqris_account_id') && config('barztyl.store.buatqris_secret')){
   $res=Http::asForm()->post('https://api.buatqris.site',['action'=>'api_create_qris','account_id'=>config('barztyl.store.buatqris_account_id'),'secret_token'=>config('barztyl.store.buatqris_secret'),'amount'=>$plan['price'],'description'=>'Barztyl '.$order->reference,'callback_url'=>url('/api/client/store/webhook')]);
   $data=$res->json('data') ?? [];
   $order->update(['transaction_id'=>$data['transaction_id']??null,'qr_url'=>$data['qr_url']??($data['payment_url']??null)]);
  }
  return response()->json(['data'=>$order],201);
 }
 public function show(StoreOrder $order){ if($order->status==='pending' && $order->expires_at?->isPast()) $order->update(['status'=>'expired']); return response()->json(['data'=>$order]); }
 public function webhook(Request $r){
  $secret=config('barztyl.store.buatqris_secret'); $sig=$r->header('X-BuatQris-Signature','');
  if($secret && !hash_equals('sha256='.hash_hmac('sha256',$r->getContent(),$secret),$sig)) abort(401);
  if($r->input('event')==='payment.success'){ StoreOrder::where('transaction_id',$r->input('transaction_id'))->update(['status'=>'paid','paid_at'=>now()]); }
  return response()->json(['ok'=>true]);
 }
}
