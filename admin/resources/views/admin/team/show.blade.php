@extends('layouts.admin')
@section('title', $head->name.' – Team')
@section('breadcrumb', 'Team dashboard')
@section('content')
@php
    $s = $data['summary'];
    $series = collect($data['series']);
    $maxPoints = max(1, $series->max('points'));
    $tabs = ['this_month' => 'This month', 'prev_month' => 'Previous month', 'year' => 'This year'];
@endphp

<a href="{{ route('admin.team.index') }}" class="inline-flex items-center gap-1 text-xs text-gray-500 hover:text-gray-700 mb-4">
    <svg class="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"/></svg>
    Back to Team
</a>

<div class="flex flex-wrap items-center justify-between gap-3 mb-4">
    <div>
        <h2 class="text-lg font-bold text-gray-900">{{ $head->name }}</h2>
        <p class="text-xs text-gray-400">{{ $head->email }}</p>
    </div>
    <div class="flex gap-2">
        @foreach($tabs as $key => $label)
            <a href="{{ route('admin.team.show', ['user' => $head, 'period' => $key]) }}"
               class="px-3 py-1.5 text-xs rounded-full border {{ $period === $key ? 'bg-purple-700 text-white border-purple-700' : 'bg-white text-gray-600 border-gray-300 hover:bg-gray-50' }}">{{ $label }}</a>
        @endforeach
    </div>
</div>

<div class="grid grid-cols-2 lg:grid-cols-4 gap-4 mb-6">
    @foreach([
        ['Total members', $s['members']],
        ['Attendance', $s['attendance_percent'] === null ? '—' : $s['attendance_percent'].'%'],
        ['Total points', $s['total_points']],
        ['Avg points / member', $s['average_points']],
    ] as [$label, $value])
        <div class="bg-white border border-gray-200 rounded-lg p-4">
            <div class="text-2xl font-bold text-purple-700">{{ $value }}</div>
            <div class="text-xs text-gray-400 mt-1">{{ $label }}</div>
        </div>
    @endforeach
</div>

<div class="grid grid-cols-1 lg:grid-cols-2 gap-4 mb-6">
    <div class="bg-white border border-gray-200 rounded-lg p-4">
        <h3 class="text-sm font-bold text-gray-900 mb-3">Points per month (last 12 months)</h3>
        <div class="flex items-end gap-1.5 h-32 border-b border-gray-200">
            @foreach($series as $point)
                <div class="flex-1 bg-purple-500 rounded-t" style="height: {{ round($point['points'] / $maxPoints * 100) }}%; min-height: 2px" title="{{ $point['month'] }}: {{ $point['points'] }} pts"></div>
            @endforeach
        </div>
        <div class="flex gap-1.5 mt-1">
            @foreach($series as $point)
                <span class="flex-1 text-center text-[10px] text-gray-400">{{ $point['label'] }}</span>
            @endforeach
        </div>
    </div>
    <div class="bg-white border border-gray-200 rounded-lg p-4">
        <h3 class="text-sm font-bold text-gray-900 mb-3">Attendance % per month (last 12 months)</h3>
        <div class="flex items-end gap-1.5 h-32 border-b border-gray-200">
            @foreach($series as $point)
                <div class="flex-1 bg-teal-400 rounded-t" style="height: {{ $point['attendance_percent'] }}%; min-height: 2px" title="{{ $point['month'] }}: {{ $point['attendance_percent'] }}%"></div>
            @endforeach
        </div>
        <div class="flex gap-1.5 mt-1">
            @foreach($series as $point)
                <span class="flex-1 text-center text-[10px] text-gray-400">{{ $point['label'] }}</span>
            @endforeach
        </div>
    </div>
</div>

<div class="bg-white border border-gray-200 rounded-lg overflow-x-auto">
    <table class="w-full text-xs">
        <thead class="bg-gray-50 text-left text-gray-500">
            <tr>
                <th class="px-4 py-3">Member</th>
                <th class="px-4 py-3">Phone</th>
                <th class="px-4 py-3">Email</th>
                <th class="px-4 py-3">Qualification</th>
                <th class="px-4 py-3">Gender</th>
                <th class="px-4 py-3">Attendance</th>
                <th class="px-4 py-3">Points</th>
            </tr>
        </thead>
        <tbody class="divide-y divide-gray-100">
            @forelse($data['members'] as $m)
                <tr>
                    <td class="px-4 py-3 font-medium text-gray-800">{{ $m['name'] ?: '—' }}</td>
                    <td class="px-4 py-3">{{ $m['phone'] }}</td>
                    <td class="px-4 py-3">{{ $m['email'] }}</td>
                    <td class="px-4 py-3">{{ $m['qualification'] }}</td>
                    <td class="px-4 py-3 capitalize">{{ $m['gender'] }}</td>
                    <td class="px-4 py-3">{{ $m['attendance_percent'] === null ? '—' : $m['attendance_percent'].'%' }}</td>
                    <td class="px-4 py-3">{{ $m['points'] }}</td>
                </tr>
            @empty
                <tr><td colspan="7" class="px-4 py-6 text-center text-gray-400">No members yet.</td></tr>
            @endforelse
        </tbody>
    </table>
</div>
@endsection
