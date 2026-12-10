<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Models\TeamAttendance;
use App\Models\TeamMember;
use App\Models\User;
use App\Services\TeamAccessService;
use App\Services\TeamStatsService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class TeamController extends Controller
{
    public function index(): View
    {
        $heads = User::query()
            ->where('team_access', true)
            ->orWhereHas('teamMembers')
            ->orderBy('name')
            ->get(['id', 'name', 'email', 'login_id', 'team_access'])
            ->map(fn (User $head) => [
                'user' => $head,
                'stats' => TeamStatsService::dashboard($head, 'this_month', false),
            ]);

        return view('admin.team.index', [
            'mode' => TeamAccessService::mode(),
            'heads' => $heads,
        ]);
    }

    public function show(Request $request, User $user): View
    {
        abort_unless($user->team_access || $user->teamMembers()->exists(), 404);

        $period = in_array($request->query('period'), TeamStatsService::PERIODS, true)
            ? $request->query('period')
            : 'this_month';

        return view('admin.team.show', [
            'head' => $user,
            'period' => $period,
            'data' => TeamStatsService::dashboard($user, $period, true, $request->query('from'), $request->query('to')),
        ]);
    }

    public function updateSettings(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'mode' => ['required', Rule::in(TeamAccessService::MODES)],
        ]);

        AppSetting::set('team_mode', $data['mode']);

        return back()->with('success', 'Team feature settings saved.');
    }

    public function searchUsers(Request $request): JsonResponse
    {
        $term = trim((string) $request->query('q', ''));
        $like = '%'.str_replace(['!', '%', '_'], ['!!', '!%', '!_'], $term).'%';

        $users = User::query()
            ->where('role', '!=', 'admin')
            ->when($term !== '', fn ($q) => $q->where(function ($q) use ($like) {
                $q->whereRaw("name like ? escape '!'", [$like])
                    ->orWhereRaw("email like ? escape '!'", [$like])
                    ->orWhereRaw("login_id like ? escape '!'", [$like]);
            }))
            ->orderBy('name')
            ->limit(20)
            ->get(['id', 'name', 'email', 'login_id', 'team_access']);

        return response()->json(['users' => $users]);
    }

    public function grant(Request $request): RedirectResponse
    {
        $data = $request->validate(['user_id' => ['required', 'integer', 'exists:users,id']]);

        User::whereKey($data['user_id'])->update(['team_access' => true]);

        return back()->with('success', 'Access granted.');
    }

    public function revoke(User $user): RedirectResponse
    {
        $user->forceFill(['team_access' => false])->save();

        return back()->with('success', 'Access revoked.');
    }

    public function markAttendance(Request $request, TeamMember $member): RedirectResponse
    {
        $data = $request->validate([
            'date' => ['required', 'date_format:Y-m-d', 'before_or_equal:'.TeamStatsService::today()->toDateString()],
            'status' => ['required', Rule::in(TeamAttendance::STATUSES)],
        ]);

        TeamAttendance::updateOrCreate(
            ['team_member_id' => $member->id, 'date' => $data['date']],
            ['status' => $data['status']],
        );

        return back()->with('success', 'Attendance saved.');
    }

    public function destroyMember(TeamMember $member): RedirectResponse
    {
        $member->delete();

        return back()->with('success', 'Member removed.');
    }
}
