@extends('layouts.admin')
@section('title', 'Team')
@section('breadcrumb', 'Control who can add team members in the app')
@section('content')
<div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-6">
    <div class="bg-white border border-gray-200 rounded-lg p-6">
        <h2 class="text-sm font-bold text-gray-900 mb-4">Team feature visibility</h2>
        <form action="{{ route('admin.team.settings') }}" method="POST" class="space-y-3">
            @csrf @method('PUT')
            @foreach(['hidden' => 'Hidden from everyone', 'all' => 'Visible to all users', 'selected' => 'Visible only to selected users'] as $value => $label)
                <label class="flex items-center gap-2 text-sm text-gray-700 cursor-pointer">
                    <input type="radio" name="mode" value="{{ $value }}" {{ $mode === $value ? 'checked' : '' }}>
                    {{ $label }}
                </label>
            @endforeach
            <div class="flex justify-end pt-3 border-t border-gray-100">
                <button type="submit" class="bg-blue-600 hover:bg-blue-700 text-white text-sm font-medium px-5 py-2 rounded transition-colors">Save</button>
            </div>
        </form>
    </div>

    <div class="bg-white border border-gray-200 rounded-lg p-6">
        <h2 class="text-sm font-bold text-gray-900 mb-1">Selected users</h2>
        <p class="text-[11px] text-gray-400 mb-4">Only used when visibility is "selected users".</p>
        <form action="{{ route('admin.team.grant') }}" method="POST" class="flex gap-2 mb-3">
            @csrf
            <input type="email" name="email" required placeholder="user@email.com" value="{{ old('email') }}"
                   class="flex-1 px-3 py-2 text-xs border @error('email') border-red-400 @else border-gray-300 @enderror rounded focus:outline-none focus:ring-2 focus:ring-blue-500">
            <button type="submit" class="bg-blue-600 hover:bg-blue-700 text-white text-sm font-medium px-4 py-2 rounded">Grant</button>
        </form>
        @error('email')
            <p class="text-red-500 text-xs mb-2">{{ $message }}</p>
        @enderror
        <ul class="divide-y divide-gray-100">
            @forelse($granted as $user)
                <li class="flex items-center justify-between py-2 text-xs">
                    <span>{{ $user->name }} <span class="text-gray-400">{{ $user->email }}</span></span>
                    <form action="{{ route('admin.team.revoke', $user) }}" method="POST">
                        @csrf @method('DELETE')
                        <button type="submit" class="text-red-600 hover:underline">Revoke</button>
                    </form>
                </li>
            @empty
                <li class="py-2 text-xs text-gray-400">No users selected.</li>
            @endforelse
        </ul>
    </div>
</div>

<div class="bg-white border border-gray-200 rounded-lg overflow-x-auto">
    <table class="w-full text-xs">
        <thead class="bg-gray-50 text-left text-gray-500">
            <tr>
                <th class="px-4 py-3">Owner</th>
                <th class="px-4 py-3">Phone</th>
                <th class="px-4 py-3">Email</th>
                <th class="px-4 py-3">Qualification</th>
                <th class="px-4 py-3">Gender</th>
                <th class="px-4 py-3">Added</th>
                <th class="px-4 py-3"></th>
            </tr>
        </thead>
        <tbody class="divide-y divide-gray-100">
            @forelse($members as $member)
                <tr>
                    <td class="px-4 py-3">{{ $member->user?->name }}<div class="text-gray-400">{{ $member->user?->email }}</div></td>
                    <td class="px-4 py-3">{{ $member->phone }}</td>
                    <td class="px-4 py-3">{{ $member->email }}</td>
                    <td class="px-4 py-3">{{ $member->qualification }}</td>
                    <td class="px-4 py-3 capitalize">{{ $member->gender }}</td>
                    <td class="px-4 py-3">{{ $member->created_at->format('d M Y') }}</td>
                    <td class="px-4 py-3 text-right">
                        <form action="{{ route('admin.team.members.destroy', $member) }}" method="POST" onsubmit="return confirm('Remove this member?')">
                            @csrf @method('DELETE')
                            <button type="submit" class="text-red-600 hover:underline">Remove</button>
                        </form>
                    </td>
                </tr>
            @empty
                <tr><td colspan="7" class="px-4 py-6 text-center text-gray-400">No team members yet.</td></tr>
            @endforelse
        </tbody>
    </table>
</div>
<div class="mt-4">{{ $members->links() }}</div>
@endsection
