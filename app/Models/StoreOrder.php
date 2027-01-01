<?php declare(strict_types=1); namespace Pterodactyl\Models; use Illuminate\Database\Eloquent\Model;
class StoreOrder extends Model { protected $guarded=[]; protected $casts=['expires_at'=>'datetime','paid_at'=>'datetime','server_expires_at'=>'datetime']; }
