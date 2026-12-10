<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('team_members', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('phone', 20);
            $table->string('email');
            $table->string('qualification');
            $table->string('gender', 10);
            $table->timestamps();

            $table->unique(['user_id', 'email']);
        });

        Schema::table('users', function (Blueprint $table) {
            $table->boolean('team_access')->default(false);
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn('team_access');
        });

        Schema::dropIfExists('team_members');
    }
};
