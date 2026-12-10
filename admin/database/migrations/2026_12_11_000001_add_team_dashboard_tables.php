<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('team_members', function (Blueprint $table) {
            $table->string('name')->nullable()->after('user_id');
        });

        Schema::create('team_attendances', function (Blueprint $table) {
            $table->id();
            $table->foreignId('team_member_id')->constrained()->cascadeOnDelete();
            $table->date('date');
            $table->string('status', 10);
            $table->timestamps();

            $table->unique(['team_member_id', 'date']);
        });

        Schema::create('team_points', function (Blueprint $table) {
            $table->id();
            $table->foreignId('team_member_id')->constrained()->cascadeOnDelete();
            $table->unsignedSmallInteger('year');
            $table->unsignedTinyInteger('month');
            $table->unsignedInteger('points');
            $table->timestamps();

            $table->unique(['team_member_id', 'year', 'month']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('team_points');
        Schema::dropIfExists('team_attendances');

        Schema::table('team_members', function (Blueprint $table) {
            $table->dropColumn('name');
        });
    }
};
