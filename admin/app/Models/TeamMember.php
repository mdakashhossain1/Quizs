<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TeamMember extends Model
{
    public const GENDERS = ['male', 'female', 'other'];

    protected $fillable = ['user_id', 'phone', 'email', 'qualification', 'gender'];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
