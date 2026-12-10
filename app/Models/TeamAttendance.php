<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TeamAttendance extends Model
{
    public const PRESENT = 'present';
    public const ABSENT = 'absent';
    public const STATUSES = [self::PRESENT, self::ABSENT];

    protected $fillable = ['team_member_id', 'date', 'status'];

    public function member(): BelongsTo
    {
        return $this->belongsTo(TeamMember::class, 'team_member_id');
    }
}
