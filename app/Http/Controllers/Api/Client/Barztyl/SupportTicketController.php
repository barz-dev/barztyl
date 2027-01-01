<?php declare(strict_types=1); namespace Pterodactyl\Http\Controllers\Api\Client\Barztyl;
use Illuminate\Http\Request; use Pterodactyl\Http\Controllers\Controller; use Pterodactyl\Models\SupportTicket;
class SupportTicketController extends Controller {
 public function index(Request $r){ $q=SupportTicket::with(['user:id,username','messages'])->latest(); if(!$r->user()->root_admin) $q->where('user_id',$r->user()->id); return response()->json(['data'=>$q->limit(100)->get()]); }
 public function store(Request $r){ abort_if($r->user()->root_admin,403,'Admin/owner hanya bisa melihat dan membalas tiket.'); $d=$r->validate(['subject'=>'required|string|max:160','body'=>'required|string|max:5000']); $t=SupportTicket::create(['user_id'=>$r->user()->id,'subject'=>$d['subject']]); $t->messages()->create(['user_id'=>$r->user()->id,'body'=>$d['body']]); return response()->json(['data'=>$t->load(['user:id,username','messages'])],201); }
 public function reply(Request $r, SupportTicket $ticket){ abort_unless($r->user()->root_admin || $ticket->user_id===$r->user()->id,403); $d=$r->validate(['body'=>'required|string|max:5000']); $ticket->messages()->create(['user_id'=>$r->user()->id,'body'=>$d['body']]); $ticket->update(['status'=>$r->user()->root_admin?'answered':'open']); return response()->json(['data'=>$ticket->load(['user:id,username','messages'])]); }
}
