<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\TeamMember;
use App\Services\TeamAccessService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class TeamController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();

        if (! TeamAccessService::allowedFor($user)) {
            return response()->json(['success' => true, 'enabled' => false, 'members' => []]);
        }

        return response()->json([
            'success' => true,
            'enabled' => true,
            'members' => $user->teamMembers()->latest()->get()->map(fn (TeamMember $m) => $this->payload($m)),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $user = $request->user();

        if (! TeamAccessService::allowedFor($user)) {
            return response()->json(['success' => false, 'message' => 'Team feature is not available.'], 403);
        }

        $data = $request->validate([
            'phone' => ['required', 'string', 'regex:/^\+?[0-9]{7,15}$/'],
            'email' => [
                'required', 'email', 'max:255',
                Rule::unique('team_members', 'email')->where('user_id', $user->id),
            ],
            'qualification' => ['required', 'string', 'max:100'],
            'gender' => ['required', Rule::in(TeamMember::GENDERS)],
        ]);

        $member = $user->teamMembers()->create($data);

        return response()->json(['success' => true, 'member' => $this->payload($member)], 201);
    }

    public function destroy(Request $request, TeamMember $member): JsonResponse
    {
        abort_unless($member->user_id === $request->user()->id, 404);

        $member->delete();

        return response()->json(['success' => true]);
    }

    private function payload(TeamMember $member): array
    {
        return [
            'id' => $member->id,
            'phone' => $member->phone,
            'email' => $member->email,
            'qualification' => $member->qualification,
            'gender' => $member->gender,
        ];
    }
}
