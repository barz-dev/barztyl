<?php declare(strict_types=1); namespace Pterodactyl\Models; use Illuminate\Database\Eloquent\Model;
class SupportTicket extends Model { protected $guarded=[]; public function user(){return $this->belongsTo(User::class);} public function messages(){return $this->hasMany(SupportTicketMessage::class,'ticket_id')->with('user:id,username,root_admin');} }
