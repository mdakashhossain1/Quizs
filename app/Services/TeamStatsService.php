<?php

namespace App\Services;

use App\Models\TeamAttendance;
use App\Models\TeamMember;
use App\Models\TeamPoint;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Collection;

class TeamStatsService
{
    public const POINTS_WINDOW_START = 20;
    public const POINTS_WINDOW_END = 24;
    public const PERIODS = ['today', 'yesterday', 'last_7_days', 'this_month', 'prev_month', 'year', 'custom'];

    private const MAX_CUSTOM_DAYS = 366;
    private const SERIES_MONTHS = 12;

    public static function today(): Carbon
    {
        return TargetService::businessToday();
    }

    public static function pointsWindow(?Carbon $today = null): array
    {
        $today ??= self::today();
        $open = $today->day >= self::POINTS_WINDOW_START && $today->day <= self::POINTS_WINDOW_END;

        $nextOpens = $today->copy()->day(self::POINTS_WINDOW_START);
        if ($today->day > self::POINTS_WINDOW_END) {
            $nextOpens = $today->copy()->addMonthNoOverflow()->day(self::POINTS_WINDOW_START);
        }

        return [
            'open' => $open,
            'year' => $today->year,
            'month' => $today->month,
            'start_day' => self::POINTS_WINDOW_START,
            'end_day' => self::POINTS_WINDOW_END,
            'days_left' => $open ? self::POINTS_WINDOW_END - $today->day + 1 : 0,
            'next_opens' => $open ? null : $nextOpens->toDateString(),
        ];
    }

    public static function periodRange(string $period, ?Carbon $today = null, ?string $customFrom = null, ?string $customTo = null): array
    {
        $today ??= self::today();

        return match ($period) {
            'today' => [$today->copy()->startOfDay(), $today->copy()->endOfDay()],
            'yesterday' => [$today->copy()->subDay()->startOfDay(), $today->copy()->subDay()->endOfDay()],
            'last_7_days' => [$today->copy()->subDays(6)->startOfDay(), $today->copy()->endOfDay()],
            'custom' => self::customRange($customFrom, $customTo, $today),
            'prev_month' => [
                $today->copy()->subMonthNoOverflow()->startOfMonth(),
                $today->copy()->subMonthNoOverflow()->endOfMonth(),
            ],
            'year' => [$today->copy()->startOfYear(), $today->copy()->endOfYear()],
            default => [$today->copy()->startOfMonth(), $today->copy()->endOfMonth()],
        };
    }

    public static function dashboard(
        User $head,
        string $period = 'this_month',
        bool $withSeries = true,
        ?string $customFrom = null,
        ?string $customTo = null,
    ): array {
        $period = in_array($period, self::PERIODS, true) ? $period : 'this_month';
        $today = self::today();
        [$from, $to] = self::periodRange($period, $today, $customFrom, $customTo);

        $members = $head->teamMembers()->orderBy('name')->orderBy('id')->get();
        $ids = $members->pluck('id');

        $attendance = self::attendanceByMember($ids, $from, $to);
        $points = self::pointsByMember($ids, $from, $to);

        $rows = $members->map(fn (TeamMember $m) => [
            'id' => $m->id,
            'name' => $m->name,
            'phone' => $m->phone,
            'email' => $m->email,
            'qualification' => $m->qualification,
            'gender' => $m->gender,
            'attendance_percent' => self::percent($attendance[$m->id]['present'] ?? 0, $attendance[$m->id]['total'] ?? 0),
            'points' => $points[$m->id] ?? 0,
        ])->values();

        $present = collect($attendance)->sum('present');
        $total = collect($attendance)->sum('total');
        $totalPoints = (int) collect($points)->sum();

        return [
            'period' => $period,
            'from' => $from->toDateString(),
            'to' => $to->toDateString(),
            'summary' => [
                'members' => $members->count(),
                'attendance_percent' => self::percent($present, $total),
                'total_points' => $totalPoints,
                'average_points' => $members->count() ? round($totalPoints / $members->count(), 1) : 0,
            ],
            'members' => $rows,
            'series' => $withSeries ? self::series($ids, $today) : [],
            'points_window' => self::pointsWindow($today),
        ];
    }

    private static function customRange(?string $from, ?string $to, Carbon $today): array
    {
        try {
            $start = Carbon::createFromFormat('!Y-m-d', (string) $from);
            $end = Carbon::createFromFormat('!Y-m-d', (string) $to);
        } catch (\Throwable) {
            return [$today->copy()->startOfMonth(), $today->copy()->endOfMonth()];
        }

        if ($end->lt($start) || $start->diffInDays($end) > self::MAX_CUSTOM_DAYS) {
            return [$today->copy()->startOfMonth(), $today->copy()->endOfMonth()];
        }

        return [$start->startOfDay(), $end->endOfDay()];
    }

    public static function memberMonth(TeamMember $member, int $year, int $month): array
    {
        $from = Carbon::create($year, $month, 1)->startOfMonth();
        $to = $from->copy()->endOfMonth();

        $days = $member->attendances()
            ->whereBetween('date', [$from->toDateString(), $to->toDateString()])
            ->get()
            ->mapWithKeys(fn (TeamAttendance $a) => [(string) $a->date => $a->status]);

        $present = $days->filter(fn ($s) => $s === TeamAttendance::PRESENT)->count();

        return [
            'year' => $year,
            'month' => $month,
            'days' => (object) $days->all(),
            'attendance_percent' => self::percent($present, $days->count()),
            'points' => (int) ($member->points()->where('year', $year)->where('month', $month)->value('points') ?? 0),
            'points_window' => self::pointsWindow(),
        ];
    }

    private static function attendanceByMember(Collection $ids, Carbon $from, Carbon $to): array
    {
        $result = [];
        TeamAttendance::whereIn('team_member_id', $ids)
            ->whereBetween('date', [$from->toDateString(), $to->toDateString()])
            ->get(['team_member_id', 'status'])
            ->each(function (TeamAttendance $a) use (&$result) {
                $result[$a->team_member_id]['total'] = ($result[$a->team_member_id]['total'] ?? 0) + 1;
                if ($a->status === TeamAttendance::PRESENT) {
                    $result[$a->team_member_id]['present'] = ($result[$a->team_member_id]['present'] ?? 0) + 1;
                }
            });

        return $result;
    }

    private static function pointsByMember(Collection $ids, Carbon $from, Carbon $to): array
    {
        $result = [];
        TeamPoint::whereIn('team_member_id', $ids)
            ->get(['team_member_id', 'year', 'month', 'points'])
            ->each(function (TeamPoint $p) use (&$result, $from, $to) {
                $monthStart = Carbon::create($p->year, $p->month, 1);
                if ($monthStart->betweenIncluded($from->copy()->startOfMonth(), $to)) {
                    $result[$p->team_member_id] = ($result[$p->team_member_id] ?? 0) + $p->points;
                }
            });

        return $result;
    }

    private static function series(Collection $ids, Carbon $today): array
    {
        $first = $today->copy()->startOfMonth()->subMonthsNoOverflow(self::SERIES_MONTHS - 1);

        $points = [];
        TeamPoint::whereIn('team_member_id', $ids)->get(['year', 'month', 'points'])
            ->each(function (TeamPoint $p) use (&$points) {
                $key = sprintf('%04d-%02d', $p->year, $p->month);
                $points[$key] = ($points[$key] ?? 0) + $p->points;
            });

        $att = [];
        TeamAttendance::whereIn('team_member_id', $ids)
            ->where('date', '>=', $first->toDateString())
            ->get(['date', 'status'])
            ->each(function (TeamAttendance $a) use (&$att) {
                $key = substr((string) $a->date, 0, 7);
                $att[$key]['total'] = ($att[$key]['total'] ?? 0) + 1;
                if ($a->status === TeamAttendance::PRESENT) {
                    $att[$key]['present'] = ($att[$key]['present'] ?? 0) + 1;
                }
            });

        $series = [];
        for ($i = 0; $i < self::SERIES_MONTHS; $i++) {
            $month = $first->copy()->addMonthsNoOverflow($i);
            $key = $month->format('Y-m');
            $series[] = [
                'month' => $key,
                'label' => $month->format('M'),
                'points' => $points[$key] ?? 0,
                'attendance_percent' => self::percent($att[$key]['present'] ?? 0, $att[$key]['total'] ?? 0) ?? 0,
            ];
        }

        return $series;
    }

    private static function percent(int $present, int $total): ?int
    {
        return $total > 0 ? (int) round($present / $total * 100) : null;
    }
}
