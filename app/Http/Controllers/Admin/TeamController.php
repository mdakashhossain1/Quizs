<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\AppSetting;
use App\Models\TeamMember;
use App\Models\User;
use App\Services\TeamAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

class TeamController extends Controller
{
    public function index(): View
    {
        return view('admin.team.index', [
            'mode' => TeamAccessService::mode(),
            'granted' => User::where('team_access', true)->orderBy('name')->get(['id', 'name', 'email']),
            'members' => TeamMember::with('user:id,name,email')->latest()->paginate(20),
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

    public function destroyMember(TeamMember $member): RedirectResponse
    {
        $member->delete();

        return back()->with('success', 'Member removed.');
    }
}
