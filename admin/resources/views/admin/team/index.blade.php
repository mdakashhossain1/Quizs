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
        <form id="grant-form" action="{{ route('admin.team.grant') }}" method="POST" class="hidden">
            @csrf
            <input type="hidden" name="user_id" id="grant-user-id">
        </form>
        <div class="relative mb-3" id="user-picker" data-url="{{ route('admin.team.users') }}">
            <input type="text" id="user-search" autocomplete="off" placeholder="Search by name, email or username"
                   class="w-full px-3 py-2 text-xs border border-gray-300 rounded focus:outline-none focus:ring-2 focus:ring-blue-500">
            <div id="user-results" class="hidden absolute z-20 left-0 right-0 mt-1 bg-white border border-gray-200 rounded-lg shadow-lg max-h-64 overflow-y-auto"></div>
        </div>
        @error('user_id')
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

<script>
(function () {
    const picker = document.getElementById('user-picker');
    const input = document.getElementById('user-search');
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

    function open() { results.classList.remove('hidden'); search(); }

    input.addEventListener('focus', open);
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
