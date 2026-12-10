import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';
import '../widgets/team_widgets.dart';
import 'team_member_screen.dart';
import 'team_points_screen.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  static const _periods = [
    'today',
    'yesterday',
    'last_7_days',
    'this_month',
    'prev_month',
    'year',
    'custom',
  ];

  String _period = 'this_month';
  DateTimeRange? _range;
  TeamDashboard? _data;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final data = await TeamService.instance.dashboard(
        _period,
        from: _range?.start,
        to: _range?.end,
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

  Future<void> _openForm() async {
    final added = await showModalBottomSheet<TeamMember>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _AddMemberSheet(),
    );
    if (added != null && mounted) _load();
  }

  Future<void> _openMember(TeamMember member) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TeamMemberScreen(member: member)),
    );
    if (mounted) _load();
  }

  Future<void> _openPoints() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const TeamPointsScreen()),
    );
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TeamTheme.background,
    appBar: TeamTheme.appBar(AppStrings.t('team_title')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _openForm,
      backgroundColor: QuizColors.purple,
      foregroundColor: Colors.white,
      elevation: 3,
      icon: const Icon(Icons.person_add_alt_1_rounded),
      label: Text(
        AppStrings.t('team_new_member'),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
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
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          _periodChips(),
          if (_period == 'custom' && _range != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                '${TeamService.dateKey(_range!.start)}  →  ${TeamService.dateKey(_range!.end)}',
                style: const TextStyle(fontSize: 12, color: TeamTheme.muted),
              ),
            ),
          if (_failed)
            TextButton(
              onPressed: _load,
              child: Text(AppStrings.t('team_load_failed')),
            ),
          const SizedBox(height: 14),
          _statGrid(data.summary),
          const SizedBox(height: 14),
          _chart(data.series),
          const SizedBox(height: 14),
          _pointsBanner(data.pointsWindow),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                Text(
                  AppStrings.t('team_members_title'),
                  style: TeamTheme.heading,
                ),
                const SizedBox(width: 8),
                Text(
                  '${data.members.length}',
                  style: const TextStyle(color: TeamTheme.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          if (data.members.isEmpty)
            TeamCard(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Column(
                children: [
                  const Icon(
                    Icons.groups_2_outlined,
                    size: 40,
                    color: TeamTheme.muted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.t('team_empty'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: TeamTheme.muted),
                  ),
                ],
              ),
            )
          else
            for (final m in data.members) _memberTile(m),
        ],
      ),
    );
  }

  Widget _periodChips() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: TeamTheme.border),
    ),
    child: DropdownButtonFormField<String>(
      key: ValueKey('$_period${_range?.start}${_range?.end}'),
      initialValue: _period,
      isExpanded: true,
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: QuizColors.purple,
      ),
      borderRadius: BorderRadius.circular(14),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w500,
        fontSize: 14,
        color: TeamTheme.ink,
      ),
      decoration: const InputDecoration(
        border: InputBorder.none,
        prefixIcon: Icon(
          Icons.calendar_month_rounded,
          color: QuizColors.purple,
          size: 20,
        ),
        prefixIconConstraints: BoxConstraints(minWidth: 32),
        contentPadding: EdgeInsets.symmetric(vertical: 12),
      ),
      items: [
        for (final p in _periods)
          DropdownMenuItem(
            value: p,
            child: Text(AppStrings.t('team_period_$p')),
          ),
      ],
      onChanged: (p) {
        if (p == null) return;
        if (p == 'custom') {
          _pickRange();
          return;
        }
        if (p == _period) return;
        setState(() {
          _period = p;
          _range = null;
        });
        _load();
      },
    ),
  );

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _range,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _period = 'custom';
      _range = picked;
    });
    _load();
  }

  Widget _statGrid(TeamSummary s) {
    final cards = [
      (
        'team_stat_members',
        '${s.members}',
        Icons.groups_rounded,
        QuizColors.purple,
      ),
      (
        'team_stat_attendance',
        s.attendancePercent == null ? '—' : '${s.attendancePercent}%',
        Icons.fact_check_rounded,
        TeamTheme.good,
      ),
      (
        'team_stat_points',
        '${s.totalPoints}',
        Icons.emoji_events_rounded,
        TeamTheme.warn,
      ),
      (
        'team_stat_avg',
        s.averagePoints.toStringAsFixed(s.averagePoints % 1 == 0 ? 0 : 1),
        Icons.trending_up_rounded,
        const Color(0xFF2B6CB0),
      ),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.85,
      children: [
        for (final (key, value, icon, color) in cards)
          TeamCard(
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
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 21,
                            height: 1.15,
                            color: TeamTheme.ink,
                          ),
                        ),
                      ),
                      Text(
                        AppStrings.t(key),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: TeamTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _chart(List<TeamSeriesPoint> series) {
    final last = series.length > 6 ? series.sublist(series.length - 6) : series;
    final maxPoints = last.fold<int>(1, (m, p) => p.points > m ? p.points : m);
    return TeamCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.t('team_chart_points'), style: TeamTheme.heading),
          const SizedBox(height: 14),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, p) in last.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${p.points}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: i == last.length - 1
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: i == last.length - 1
                                  ? QuizColors.purple
                                  : TeamTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 4 + 84 * p.points / maxPoints,
                            decoration: BoxDecoration(
                              color: i == last.length - 1
                                  ? QuizColors.purple
                                  : const Color(0xFFD9C4EE),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.label,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: TeamTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pointsBanner(PointsWindow w) => TeamNotice(
    open: w.open,
    text: w.open
        ? '${AppStrings.t('team_points_open')} ${w.daysLeft}'
        : '${AppStrings.t('team_points_closed')} ${w.nextOpens ?? ''}',
    action: w.open
        ? FilledButton(
            onPressed: _openPoints,
            style: FilledButton.styleFrom(
              backgroundColor: QuizColors.purple,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(0, 38),
            ),
            child: Text(AppStrings.t('team_add_points')),
          )
        : null,
  );

  Widget _memberTile(TeamMember m) {
    final (fg, bg) = TeamTheme.attendanceColors(m.attendancePercent);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TeamCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => _openMember(m),
        child: Row(
          children: [
            TeamAvatar(m.displayName),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: TeamTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${m.qualification} · ${m.phone}',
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
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    m.attendancePercent == null
                        ? '—'
                        : '${m.attendancePercent}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${m.points} pts',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: TeamTheme.muted,
                  ),
                ),
              ],
            ),
            const Icon(Icons.chevron_right_rounded, color: TeamTheme.muted),
          ],
        ),
      ),
    );
  }
}

class _AddMemberSheet extends StatefulWidget {
  const _AddMemberSheet();

  @override
  State<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends State<_AddMemberSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _qualification = TextEditingController();
  String _gender = 'male';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _qualification.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final member = await TeamService.instance.add(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        qualification: _qualification.text.trim(),
        gender: _gender,
      );
      if (mounted) Navigator.of(context).pop(member);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppStrings.t('team_load_failed');
        });
      }
    }
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? AppStrings.t('team_required') : null;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: TeamTheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t('team_new_member'),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  color: TeamTheme.ink,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: TeamTheme.field(
                  AppStrings.t('team_name'),
                  Icons.person_outline_rounded,
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: TeamTheme.field(
                  AppStrings.t('team_phone'),
                  Icons.phone_outlined,
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(value)
                      ? null
                      : AppStrings.t('team_phone_invalid');
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: TeamTheme.field(
                  AppStrings.t('team_email'),
                  Icons.mail_outline_rounded,
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                      ? null
                      : AppStrings.t('team_email_invalid');
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _qualification,
                textInputAction: TextInputAction.done,
                decoration: TeamTheme.field(
                  AppStrings.t('team_qualification'),
                  Icons.school_outlined,
                ),
                validator: _required,
              ),
              const SizedBox(height: 16),
              Text(
                AppStrings.t('team_gender'),
                style: const TextStyle(fontSize: 13, color: TeamTheme.muted),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: QuizColors.purple,
                    selectedForegroundColor: Colors.white,
                    foregroundColor: TeamTheme.ink,
                  ),
                  segments: [
                    for (final g in const ['male', 'female', 'other'])
                      ButtonSegment(
                        value: g,
                        label: Text(AppStrings.t('gender_$g')),
                      ),
                  ],
                  selected: {_gender},
                  onSelectionChanged: (s) => setState(() => _gender = s.first),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: TeamTheme.bad)),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: QuizColors.purple,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(AppStrings.t('team_add_member')),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
