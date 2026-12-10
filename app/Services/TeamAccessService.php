<?php

namespace App\Services;

use App\Models\AppSetting;
use App\Models\User;

class TeamAccessService
{
    public const MODE_HIDDEN = 'hidden';
    public const MODE_ALL = 'all';
    public const MODE_SELECTED = 'selected';
    public const MODES = [self::MODE_HIDDEN, self::MODE_ALL, self::MODE_SELECTED];

    public static function mode(): string
    {
        $mode = AppSetting::get('team_mode', self::MODE_HIDDEN);

        return in_array($mode, self::MODES, true) ? $mode : self::MODE_HIDDEN;
    }

    public static function allowedFor(User $user): bool
    {
        return match (self::mode()) {
            self::MODE_ALL => true,
            self::MODE_SELECTED => (bool) $user->team_access,
            default => false,
        };
    }
}
