import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';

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

  bool get _isCurrentMonth => _month.year == _today.year && _month.month == _today.month;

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
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('team_attendance_saved'))));
      await _load();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('team_load_failed'))));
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
    backgroundColor: const Color(0xFFFCFAFE),
    appBar: AppBar(
      backgroundColor: QuizColors.darkPurple,
      foregroundColor: Colors.white,
      title: Text(
        widget.member.displayName,
        style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
      ),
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
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => _shiftMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Text(
              '${_monthName(_month.month)} ${_month.year}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            IconButton(
              onPressed: _isCurrentMonth ? null : () => _shiftMonth(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        Row(
          children: [
            _stat(
              AppStrings.t('team_stat_attendance'),
              data.attendancePercent == null ? '—' : '${data.attendancePercent}%',
            ),
            const SizedBox(width: 10),
            _stat(AppStrings.t('team_points_hint'), '${data.points}'),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          AppStrings.t('team_attendance'),
          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (var i = 0; i < leading; i++) const SizedBox.shrink(),
            for (var d = 1; d <= daysInMonth; d++) _dayCell(DateTime(_month.year, _month.month, d), data),
          ],
        ),
        const SizedBox(height: 16),
        if (_selected != null) ...[
          Text(
            '${AppStrings.t('team_mark_for')} ${TeamService.dateKey(_selected!)}',
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _saving ? null : () => _mark(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1C8A4E),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(AppStrings.t('team_present')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saving ? null : () => _mark(false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC0392B),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(AppStrings.t('team_absent')),
                ),
              ),
            ],
          ),
        ],
        if (_failed)
          TextButton(onPressed: _load, child: Text(AppStrings.t('team_load_failed'))),
      ],
    );
  }

  Widget _stat(String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: QuizColors.purple,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ),
    ),
  );

  Widget _dayCell(DateTime day, MemberMonth data) {
    final status = data.days[TeamService.dateKey(day)];
    final future = day.isAfter(_today);
    final selected = _selected != null && _selected == day;
    final color = status == 'present'
        ? const Color(0xFFC9ECD7)
        : status == 'absent'
        ? const Color(0xFFF7CCCC)
        : const Color(0xFFF1ECF7);
    return GestureDetector(
      onTap: future ? null : () => setState(() => _selected = day),
      child: Container(
        decoration: BoxDecoration(
          color: future ? const Color(0xFFF1ECF7).withValues(alpha: 0.5) : color,
          borderRadius: BorderRadius.circular(8),
          border: selected ? Border.all(color: QuizColors.purple, width: 2) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '${day.day}',
          style: TextStyle(fontSize: 12, color: future ? Colors.black38 : Colors.black87),
        ),
      ),
    );
  }

  String _monthName(int m) => const [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ][m - 1];
}
