@extends('layouts.admin')
@section('title', 'Team')
@section('breadcrumb', 'Team heads, their members, attendance and points')
@section('content')
<div class="bg-white border border-gray-200 rounded-lg p-6 mb-6">
    <h2 class="text-sm font-bold text-gray-900 mb-4">Team feature visibility</h2>
    <form action="{{ route('admin.team.settings') }}" method="POST" class="flex flex-wrap items-center gap-x-6 gap-y-3">
        @csrf @method('PUT')
        @foreach(['hidden' => 'Hidden from everyone', 'all' => 'Visible to all users', 'selected' => 'Visible only to selected users'] as $value => $label)
            <label class="flex items-center gap-2 text-sm text-gray-700 cursor-pointer">
                <input type="radio" name="mode" value="{{ $value }}" {{ $mode === $value ? 'checked' : '' }}>
                {{ $label }}
            </label>
        @endforeach
        <button type="submit" class="ml-auto bg-blue-600 hover:bg-blue-700 text-white text-sm font-medium px-5 py-2 rounded transition-colors">Save</button>
    </form>
</div>

<div class="bg-white border border-gray-200 rounded-lg">
    <div class="flex items-center justify-between px-6 py-4 border-b border-gray-100">
        <div>
            <h2 class="text-sm font-bold text-gray-900">Team heads</h2>
            <p class="text-[11px] text-gray-400">Figures are for the current month. Only the head fills attendance and points in the app.</p>
        </div>
        <button type="button" id="add-user-toggle" class="bg-blue-600 hover:bg-blue-700 text-white text-sm font-medium px-4 py-2 rounded">+ Add User</button>
    </div>

    <div id="add-user-panel" class="hidden px-6 py-4 border-b border-gray-100 bg-gray-50">
        <form id="grant-form" action="{{ route('admin.team.grant') }}" method="POST" class="hidden">
            @csrf
            <input type="hidden" name="user_id" id="grant-user-id">
        </form>
        <div class="relative max-w-md" id="user-picker" data-url="{{ route('admin.team.users') }}">
            <input type="text" id="user-search" autocomplete="off" placeholder="Search by name, email or username"
                   class="w-full px-3 py-2 text-xs border border-gray-300 rounded focus:outline-none focus:ring-2 focus:ring-blue-500">
            <div id="user-results" class="hidden absolute z-20 left-0 right-0 mt-1 bg-white border border-gray-200 rounded-lg shadow-lg max-h-64 overflow-y-auto"></div>
        </div>
        @error('user_id')
            <p class="text-red-500 text-xs mt-2">{{ $message }}</p>
        @enderror
    </div>

    <div class="overflow-x-auto">
        <table class="w-full text-xs">
            <thead class="bg-gray-50 text-left text-gray-500">
                <tr>
                    <th class="px-4 py-3 w-8"></th>
                    <th class="px-4 py-3">Head</th>
                    <th class="px-4 py-3">Email</th>
                    <th class="px-4 py-3">Members</th>
                    <th class="px-4 py-3">Attendance</th>
                    <th class="px-4 py-3">Points</th>
                    <th class="px-4 py-3">Access</th>
                    <th class="px-4 py-3 text-right">Actions</th>
                </tr>
            </thead>
            @forelse($heads as $row)
                @php($head = $row['user'])
                @php($s = $row['stats'])
                <tbody class="border-t border-gray-100" data-head="{{ $head->id }}">
                    <tr>
                        <td class="px-4 py-3">
                            <button type="button" class="tree-toggle text-gray-400 hover:text-gray-700" aria-label="Toggle members">▶</button>
                        </td>
                        <td class="px-4 py-3 font-medium text-gray-800">{{ $head->name }}</td>
                        <td class="px-4 py-3 text-gray-500">{{ $head->email }}</td>
                        <td class="px-4 py-3">{{ $s['summary']['members'] }}</td>
                        <td class="px-4 py-3">{{ $s['summary']['attendance_percent'] === null ? '—' : $s['summary']['attendance_percent'].'%' }}</td>
                        <td class="px-4 py-3">{{ $s['summary']['total_points'] }}</td>
                        <td class="px-4 py-3">
                            @if($head->team_access)
                                <span class="px-2 py-0.5 rounded-full bg-green-50 text-green-700 border border-green-200 text-[11px]">On</span>
                            @else
                                <span class="px-2 py-0.5 rounded-full bg-gray-100 text-gray-500 text-[11px]">Off</span>
                            @endif
                        </td>
                        <td class="px-4 py-3 text-right whitespace-nowrap">
                            <button type="button" class="tree-toggle text-blue-600 hover:underline mr-3">Tree view</button>
                            <a href="{{ route('admin.team.show', $head) }}" class="text-blue-600 hover:underline mr-3">Dashboard</a>
                            @if($head->team_access)
                                <form action="{{ route('admin.team.revoke', $head) }}" method="POST" class="inline" onsubmit="return confirm('Revoke Team access for {{ e($head->name) }}?')">
                                    @csrf @method('DELETE')
                                    <button type="submit" class="text-red-600 hover:underline">Revoke</button>
                                </form>
                            @endif
                        </td>
                    </tr>
                    <tr class="tree-row hidden bg-gray-50">
                        <td></td>
                        <td colspan="7" class="px-4 py-3">
                            @if($s['members']->isEmpty())
                                <p class="text-gray-400">No members added yet.</p>
                            @else
                                <ul class="border-l-2 border-purple-200 ml-2 pl-4 space-y-2">
                                    @foreach($s['members'] as $m)
                                        <li class="flex items-center gap-3">
                                            <span class="font-medium text-gray-800">{{ $m['name'] ?: $m['email'] }}</span>
                                            <span class="text-gray-400">{{ $m['phone'] }} · {{ $m['email'] }} · {{ $m['qualification'] }} · <span class="capitalize">{{ $m['gender'] }}</span></span>
                                            <span class="ml-auto w-20 text-center py-0.5 rounded-full bg-green-50 text-green-700 text-[11px]">Att. {{ $m['attendance_percent'] === null ? '—' : $m['attendance_percent'].'%' }}</span>
                                            <span class="w-20 text-center py-0.5 rounded-full bg-purple-50 text-purple-700 text-[11px]">{{ $m['points'] }} pts</span>
                                            <form action="{{ route('admin.team.members.destroy', $m['id']) }}" method="POST" onsubmit="return confirm('Remove this member and all their attendance and points?')">
                                                @csrf @method('DELETE')
                                                <button type="submit" class="text-red-600 hover:underline">Remove</button>
                                            </form>
                                        </li>
                                    @endforeach
                                </ul>
                            @endif
                        </td>
                    </tr>
                </tbody>
            @empty
                <tbody>
                    <tr><td colspan="8" class="px-4 py-8 text-center text-gray-400">No team heads yet. Use "Add User" to give someone access.</td></tr>
                </tbody>
            @endforelse
        </table>
    </div>
</div>

<script>
(function () {
    document.querySelectorAll('tbody[data-head]').forEach(function (body) {
        const row = body.querySelector('.tree-row');
        const arrow = body.querySelector('button[aria-label]');
        body.querySelectorAll('.tree-toggle').forEach(function (btn) {
            btn.addEventListener('click', function () {
                row.classList.toggle('hidden');
                arrow.textContent = row.classList.contains('hidden') ? '▶' : '▼';
            });
        });
    });

    const panel = document.getElementById('add-user-panel');
    const input = document.getElementById('user-search');
    document.getElementById('add-user-toggle').addEventListener('click', function () {
        panel.classList.toggle('hidden');
        if (!panel.classList.contains('hidden')) input.focus();
    });

    const picker = document.getElementById('user-picker');
    const results = document.getElementById('user-results');
    const form = document.getElementById('grant-form');
    const idField = document.getElementById('grant-user-id');
    let timer = null;
    let requestId = 0;

    function message(text) {
        results.replaceChildren();
        const p = document.createElement('p');
        p.className = 'px-3 py-3 text-xs text-gray-400';
        p.textContent = text;
        results.appendChild(p);
    }

    function render(users) {
        if (!users.length) { message('No users found.'); return; }
        results.replaceChildren();
        users.forEach(function (u) {
            const row = document.createElement('div');
            row.className = 'flex items-center justify-between gap-3 px-3 py-2 border-b border-gray-100 last:border-0';

            const info = document.createElement('div');
            info.className = 'min-w-0';
            const name = document.createElement('div');
            name.className = 'text-xs font-medium text-gray-800 truncate';
            name.textContent = u.name;
            const meta = document.createElement('div');
            meta.className = 'text-[11px] text-gray-400 truncate';
            meta.textContent = u.email + (u.login_id ? ' · ' + u.login_id : '');
            info.append(name, meta);

            const action = document.createElement(u.team_access ? 'span' : 'button');
            if (u.team_access) {
                action.className = 'text-[11px] text-green-600 whitespace-nowrap';
                action.textContent = 'Has access';
            } else {
                action.type = 'button';
                action.className = 'text-[11px] bg-blue-600 hover:bg-blue-700 text-white px-3 py-1 rounded whitespace-nowrap';
                action.textContent = 'Give access';
                action.addEventListener('click', function () {
                    idField.value = u.id;
                    form.submit();
                });
            }
            row.append(info, action);
            results.appendChild(row);
        });
    }

    function search() {
        const id = ++requestId;
        message('Searching…');
        fetch(picker.dataset.url + '?q=' + encodeURIComponent(input.value.trim()), {
            headers: { 'Accept': 'application/json' },
            credentials: 'same-origin'
        })
            .then(function (r) { return r.json(); })
            .then(function (data) { if (id === requestId) render(data.users); })
            .catch(function () { if (id === requestId) message('Could not load users.'); });
    }

    input.addEventListener('focus', function () { results.classList.remove('hidden'); search(); });
    input.addEventListener('input', function () {
        results.classList.remove('hidden');
        clearTimeout(timer);
        timer = setTimeout(search, 250);
    });
    document.addEventListener('click', function (e) {
        if (!picker.contains(e.target)) results.classList.add('hidden');
    });
})();
</script>
@endsection
