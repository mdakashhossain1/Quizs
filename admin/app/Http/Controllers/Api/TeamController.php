<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\TeamAttendance;
use App\Models\TeamMember;
use App\Services\TeamAccessService;
use App\Services\TeamStatsService;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class TeamController extends Controller
{
    private const MAX_MEMBERS = 500;

    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        if (! TeamAccessService::allowedFor($user)) {
            return response()->json(['success' => true, 'enabled' => false, 'members' => []]);
        }

        return response()->json([
            'success' => true,
            'enabled' => true,
            'members' => $user->teamMembers()->orderBy('name')->orderBy('id')->get()->map(fn (TeamMember $m) => $this->payload($m)),
        ]);
    }

    public function dashboard(Request $request): JsonResponse
    {
        $user = $this->allowedUser($request);

        return response()->json([
            'success' => true,
            ...TeamStatsService::dashboard(
                $user,
                (string) $request->query('period', 'this_month'),
                true,
                $request->query('from'),
                $request->query('to'),
            ),
        ]);
    }

    public function show(Request $request, TeamMember $member): JsonResponse
    {
        $this->ownedMember($request, $member);

        $year = (int) $request->query('year', TeamStatsService::today()->year);
        $month = (int) $request->query('month', TeamStatsService::today()->month);
        abort_unless($month >= 1 && $month <= 12 && $year >= 2020 && $year <= 2100, 422, 'Invalid month.');

        return response()->json([
            'success' => true,
            'member' => $this->payload($member),
            ...TeamStatsService::memberMonth($member, $year, $month),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $this->allowedUser($request);

        abort_if(
            $user->teamMembers()->count() >= self::MAX_MEMBERS,
            422,
            'You have reached the maximum number of team members.',
        );

        $request->merge(['email' => Str::lower(trim((string) $request->input('email')))]);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:120', 'not_regex:/[<>]/'],
            'phone' => ['required', 'string', 'regex:/^\+?[0-9]{7,15}$/'],
            'email' => [
                'required', 'email:rfc', 'max:255',
                Rule::notIn([Str::lower($user->email)]),
                Rule::unique('team_members', 'email'),
            ],
            'qualification' => ['required', 'string', 'max:100', 'not_regex:/[<>]/'],
            'gender' => ['required', Rule::in(TeamMember::GENDERS)],
        ], [
            'email.unique' => 'This email is already a member of a team.',
            'email.not_in' => 'You cannot add your own email as a team member.',
        ]);

        try {
            $member = $user->teamMembers()->create($data);
        } catch (UniqueConstraintViolationException) {
            throw ValidationException::withMessages(['email' => 'This email is already a member of a team.']);
        }

        return response()->json(['success' => true, 'member' => $this->payload($member)], 201);
    }

    public function destroy(Request $request, TeamMember $member): JsonResponse
    {
        $this->ownedMember($request, $member);

        $member->delete();

        return response()->json(['success' => true]);
    }

    public function markAttendance(Request $request, TeamMember $member): JsonResponse
    {
        $this->ownedMember($request, $member);

        $today = TeamStatsService::today()->toDateString();
        $data = $request->validate([
            'date' => ['required', 'date_format:Y-m-d', Rule::in([$today])],
            'status' => ['required', Rule::in(TeamAttendance::STATUSES)],
        ], [
            'date.in' => 'Attendance can only be marked for today.',
        ]);

        $member->attendances()->updateOrCreate(['date' => $data['date']], ['status' => $data['status']]);

        return response()->json(['success' => true]);
    }

    public function savePoints(Request $request): JsonResponse
    {
        $user = $this->allowedUser($request);
        $window = TeamStatsService::pointsWindow();

        if (! $window['open']) {
            return response()->json([
                'success' => false,
                'message' => 'Points can only be entered between the '.$window['start_day'].'th and '.$window['end_day'].'th of the month.',
            ], 422);
        }

        $data = $request->validate([
            'points' => ['required', 'array', 'min:1', 'max:500'],
            'points.*.member_id' => ['required', 'integer'],
            'points.*.points' => ['required', 'integer', 'min:0', 'max:1000000'],
        ]);

        $owned = $user->teamMembers()->pluck('id')->all();
        foreach ($data['points'] as $row) {
            abort_unless(in_array($row['member_id'], $owned, true), 422, 'Unknown team member.');
        }

        foreach ($data['points'] as $row) {
            TeamMember::find($row['member_id'])->points()->updateOrCreate(
                ['year' => $window['year'], 'month' => $window['month']],
                ['points' => $row['points']],
            );
        }

        return response()->json(['success' => true]);
    }

    private function allowedUser(Request $request)
    {
        $user = $request->user();

        abort_unless(TeamAccessService::allowedFor($user), 403, 'Team feature is not available.');

        return $user;
    }

    private function ownedMember(Request $request, TeamMember $member): void
    {
        $this->allowedUser($request);

        abort_unless($member->user_id === $request->user()->id, 404);
    }

    private function payload(TeamMember $member): array
    {
        return [
            'id' => $member->id,
            'name' => $member->name,
            'phone' => $member->phone,
            'email' => $member->email,
            'qualification' => $member->qualification,
            'gender' => $member->gender,
        ];
    }
}
