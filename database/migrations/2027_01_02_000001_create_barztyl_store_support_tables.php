<?php
declare(strict_types=1);
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
 public function up(): void {
  Schema::dropIfExists('support_ticket_messages'); Schema::dropIfExists('support_tickets'); Schema::dropIfExists('store_orders');
  Schema::create('support_tickets', function(Blueprint $t){$t->id();$t->unsignedInteger('user_id')->index();$t->string('subject');$t->string('status')->default('open');$t->timestamps();$t->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();});
  Schema::create('support_ticket_messages', function(Blueprint $t){$t->id();$t->foreignId('ticket_id')->constrained('support_tickets')->cascadeOnDelete();$t->unsignedInteger('user_id')->index();$t->text('body');$t->timestamps();$t->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();});
  Schema::create('store_orders', function(Blueprint $t){$t->id();$t->string('reference')->unique();$t->string('username');$t->string('email');$t->string('server_name');$t->string('plan');$t->unsignedInteger('memory');$t->unsignedInteger('amount')->default(0);$t->string('status')->default('pending');$t->string('transaction_id')->nullable();$t->text('qr_url')->nullable();$t->string('ip')->nullable();$t->timestamp('expires_at')->nullable();$t->timestamp('paid_at')->nullable();$t->timestamp('server_expires_at')->nullable();$t->timestamps();});
 }
 public function down(): void { Schema::dropIfExists('support_ticket_messages');Schema::dropIfExists('support_tickets');Schema::dropIfExists('store_orders'); }
};
