import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';
import '../widgets/team_widgets.dart';

class TeamMemberScreen extends StatefulWidget {
  const TeamMemberScreen({super.key, required this.member});

  final TeamMember member;

  @override
  State<TeamMemberScreen> createState() => _TeamMemberScreenState();
}

class _TeamMemberScreenState extends State<TeamMemberScreen> {
  late DateTime _month;
  late final DateTime _today;
  MemberMonth? _data;
  DateTime? _selected;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _month = DateTime(now.year, now.month);
    _selected = _today;
    _load();
  }

  bool get _isCurrentMonth =>
      _month.year == _today.year && _month.month == _today.month;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final data = await TeamService.instance.memberMonth(
        widget.member.id,
        _month.year,
        _month.month,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    if (next.isAfter(DateTime(_today.year, _today.month))) return;
    setState(() {
      _month = next;
      _selected = _isCurrentMonth ? _today : null;
      _data = null;
    });
    _load();
  }

  Future<void> _mark(bool present) async {
    final day = _selected;
    if (day == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await TeamService.instance.markAttendance(widget.member.id, day, present);
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.t('team_attendance_saved'))),
      );
      await _load();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.t('team_load_failed'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(AppStrings.t('team_remove_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.t('team_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.t('team_remove_member')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await TeamService.instance.remove(widget.member.id);
      navigator.pop();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TeamTheme.background,
    appBar: TeamTheme.appBar(
      widget.member.displayName,
      actions: [
        IconButton(
          tooltip: AppStrings.t('team_remove_member'),
          onPressed: _remove,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    ),
    body: _body(),
  );

  Widget _body() {
    final data = _data;
    if (data == null) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      return Center(
        child: TextButton(
          onPressed: _load,
          child: Text(AppStrings.t('team_load_failed')),
        ),
      );
    }
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = DateTime(_month.year, _month.month, 1).weekday - 1;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TeamCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              TeamAvatar(widget.member.displayName, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.member.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TeamTheme.heading,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.member.qualification} · ${widget.member.phone}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: TeamTheme.muted,
                      ),
                    ),
                    Text(
                      widget.member.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: TeamTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _stat(
              AppStrings.t('team_stat_attendance'),
              data.attendancePercent == null
                  ? '—'
                  : '${data.attendancePercent}%',
              Icons.fact_check_rounded,
              TeamTheme.good,
            ),
            const SizedBox(width: 12),
            _stat(
              AppStrings.t('team_points_hint'),
              '${data.points}',
              Icons.emoji_events_rounded,
              TeamTheme.warn,
            ),
          ],
        ),
        const SizedBox(height: 14),
        TeamCard(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Column(
                    children: [
                      Text(
                        '${_monthName(_month.month)} ${_month.year}',
                        style: TeamTheme.heading,
                      ),
                      Text(
                        AppStrings.t('team_attendance'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: TeamTheme.muted,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: _isCurrentMonth ? null : () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                    Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 11,
                            color: TeamTheme.muted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6,
                crossAxisSpacing: 6,
                children: [
                  for (var i = 0; i < leading; i++) const SizedBox.shrink(),
                  for (var d = 1; d <= daysInMonth; d++)
                    _dayCell(DateTime(_month.year, _month.month, d), data),
                ],
              ),
            ],
          ),
        ),
        if (_selected != null) ...[
          const SizedBox(height: 14),
          TeamCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${AppStrings.t('team_mark_for')} ${TeamService.dateKey(_selected!)}',
                  style: const TextStyle(fontSize: 13, color: TeamTheme.muted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving ? null : () => _mark(true),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        style: FilledButton.styleFrom(
                          backgroundColor: TeamTheme.good,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        label: Text(AppStrings.t('team_present')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving ? null : () => _mark(false),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        style: FilledButton.styleFrom(
                          backgroundColor: TeamTheme.bad,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        label: Text(AppStrings.t('team_absent')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (_failed)
          TextButton(
            onPressed: _load,
            child: Text(AppStrings.t('team_load_failed')),
          ),
      ],
    );
  }

  Widget _stat(String label, String value, IconData icon, Color color) =>
      Expanded(
        child: TeamCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      height: 1.15,
                      color: TeamTheme.ink,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: TeamTheme.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _dayCell(DateTime day, MemberMonth data) {
    final status = data.days[TeamService.dateKey(day)];
    final future = day.isAfter(_today);
    final selected = _selected != null && _selected == day;
    final isToday = day == _today;
    final (bg, fg) = status == 'present'
        ? (TeamTheme.goodSoft, TeamTheme.good)
        : status == 'absent'
        ? (TeamTheme.badSoft, TeamTheme.bad)
        : (TeamTheme.neutralSoft, TeamTheme.ink);
    return GestureDetector(
      onTap: future ? null : () => setState(() => _selected = day),
      child: Container(
        decoration: BoxDecoration(
          color: future ? Colors.transparent : bg,
          shape: BoxShape.circle,
          border: selected
              ? Border.all(color: QuizColors.purple, width: 2)
              : isToday
              ? Border.all(color: QuizColors.purple.withValues(alpha: 0.4))
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '${day.day}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: status != null ? FontWeight.w700 : FontWeight.w500,
            color: future ? TeamTheme.muted.withValues(alpha: 0.5) : fg,
          ),
        ),
      ),
    );
  }

  String _monthName(int m) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][m - 1];
}
