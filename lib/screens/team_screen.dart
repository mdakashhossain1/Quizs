import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';
import 'team_member_screen.dart';
import 'team_points_screen.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  static const _periods = ['this_month', 'prev_month', 'year'];

  String _period = 'this_month';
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
      final data = await TeamService.instance.dashboard(_period);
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
    backgroundColor: const Color(0xFFFCFAFE),
    appBar: AppBar(
      backgroundColor: QuizColors.darkPurple,
      foregroundColor: Colors.white,
      title: Text(
        AppStrings.t('team_title'),
        style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _openForm,
      backgroundColor: QuizColors.purple,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.person_add_alt_1_rounded),
      label: Text(AppStrings.t('team_new_member')),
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
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          _periodChips(),
          if (_failed)
            TextButton(onPressed: _load, child: Text(AppStrings.t('team_load_failed'))),
          const SizedBox(height: 12),
          _statGrid(data.summary),
          const SizedBox(height: 14),
          _chart(data.series),
          const SizedBox(height: 14),
          _pointsBanner(data.pointsWindow),
          const SizedBox(height: 18),
          Text(
            AppStrings.t('team_members_title'),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: QuizColors.purple,
            ),
          ),
          const SizedBox(height: 8),
          if (data.members.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text(AppStrings.t('team_empty'))),
            )
          else
            for (final m in data.members) _memberTile(m),
        ],
      ),
    );
  }

  Widget _periodChips() => DropdownButtonFormField<String>(
    initialValue: _period,
    decoration: const InputDecoration(
      isDense: true,
      border: OutlineInputBorder(),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    items: [
      for (final p in _periods)
        DropdownMenuItem(value: p, child: Text(AppStrings.t('team_period_$p'))),
    ],
    onChanged: (p) {
      if (p == null || p == _period) return;
      setState(() => _period = p);
      _load();
    },
  );

  Widget _statGrid(TeamSummary s) {
    final cards = [
      ('team_stat_members', '${s.members}'),
      (
        'team_stat_attendance',
        s.attendancePercent == null ? '—' : '${s.attendancePercent}%',
      ),
      ('team_stat_points', '${s.totalPoints}'),
      ('team_stat_avg', s.averagePoints.toStringAsFixed(s.averagePoints % 1 == 0 ? 0 : 1)),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 2.2,
      children: [
        for (final (key, value) in cards)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F3FA),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x0C6703BF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    color: QuizColors.purple,
                  ),
                ),
                Text(
                  AppStrings.t(key),
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F3FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x0C6703BF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('team_chart_points'),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final p in last)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text('${p.points}', style: const TextStyle(fontSize: 10)),
                          const SizedBox(height: 2),
                          Container(
                            height: 6 + 70 * p.points / maxPoints,
                            decoration: const BoxDecoration(
                              color: QuizColors.purple,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(p.label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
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

  Widget _pointsBanner(PointsWindow w) {
    final text = w.open
        ? '${AppStrings.t('team_points_open')} ${w.daysLeft}'
        : '${AppStrings.t('team_points_closed')} ${w.nextOpens ?? ''}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: w.open ? const Color(0xFFE8F7EE) : const Color(0xFFFFF6E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: w.open ? const Color(0xFF9FD8B6) : const Color(0xFFF0D28A),
        ),
      ),
      child: Row(
        children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
          if (w.open) ...[
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: _openPoints,
              style: ElevatedButton.styleFrom(
                backgroundColor: QuizColors.purple,
                foregroundColor: Colors.white,
              ),
              child: Text(AppStrings.t('team_add_points')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _memberTile(TeamMember m) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: const Color(0xFFF7F3FA),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openMember(m),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFE4D3F5),
                child: Text(
                  m.displayName.characters.first.toUpperCase(),
                  style: const TextStyle(color: QuizColors.purple, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.displayName,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${m.qualification} · ${m.phone}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    m.attendancePercent == null ? '—' : '${m.attendancePercent}%',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${m.points} pts',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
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
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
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
            Text(
              AppStrings.t('team_new_member'),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: QuizColors.purple,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: AppStrings.t('team_name')),
              validator: _required,
            ),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: AppStrings.t('team_phone')),
              validator: (v) {
                final value = v?.trim() ?? '';
                return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(value)
                    ? null
                    : AppStrings.t('team_phone_invalid');
              },
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: AppStrings.t('team_email')),
              validator: (v) {
                final value = v?.trim() ?? '';
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                    ? null
                    : AppStrings.t('team_email_invalid');
              },
            ),
            TextFormField(
              controller: _qualification,
              decoration: InputDecoration(labelText: AppStrings.t('team_qualification')),
              validator: _required,
            ),
            const SizedBox(height: 14),
            Text(AppStrings.t('team_gender')),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: [
                for (final g in const ['male', 'female', 'other'])
                  ButtonSegment(value: g, label: Text(AppStrings.t('gender_$g'))),
              ],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: QuizColors.purple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(AppStrings.t('team_add_member')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
