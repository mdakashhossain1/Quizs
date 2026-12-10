<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class TeamMember extends Model
{
    public const GENDERS = ['male', 'female', 'other'];

    protected $fillable = ['user_id', 'name', 'phone', 'email', 'qualification', 'gender'];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function attendances(): HasMany
    {
        return $this->hasMany(TeamAttendance::class);
    }

    public function points(): HasMany
    {
        return $this->hasMany(TeamPoint::class);
    }
}
