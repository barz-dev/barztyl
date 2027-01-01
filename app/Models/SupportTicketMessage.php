<?php declare(strict_types=1); namespace Pterodactyl\Models; use Illuminate\Database\Eloquent\Model;
class SupportTicketMessage extends Model { protected $guarded=[]; public function user(){return $this->belongsTo(User::class);} }
