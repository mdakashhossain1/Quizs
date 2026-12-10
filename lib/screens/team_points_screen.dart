import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';
import '../widgets/team_widgets.dart';

class TeamPointsScreen extends StatefulWidget {
  const TeamPointsScreen({super.key});

  @override
  State<TeamPointsScreen> createState() => _TeamPointsScreenState();
}

class _TeamPointsScreenState extends State<TeamPointsScreen> {
  final Map<int, TextEditingController> _controllers = {};
  TeamDashboard? _data;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final data = await TeamService.instance.dashboard('this_month');
      if (!mounted) return;
      for (final m in data.members) {
        _controllers.putIfAbsent(
          m.id,
          () => TextEditingController(text: m.points > 0 ? '${m.points}' : ''),
        );
      }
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

  Future<void> _save() async {
    final values = <int, int>{};
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      if (text.isEmpty) continue;
      final parsed = int.tryParse(text);
      if (parsed == null || parsed < 0) {
        setState(() => _error = AppStrings.t('team_required'));
        return;
      }
      values[entry.key] = parsed;
    }
    if (values.isEmpty) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await TeamService.instance.savePoints(values);
      messenger.showSnackBar(
        SnackBar(content: Text(AppStrings.t('team_points_saved'))),
      );
      navigator.pop(true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.t('team_load_failed'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TeamTheme.background,
    appBar: TeamTheme.appBar(AppStrings.t('team_add_points')),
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
    final window = data.pointsWindow;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TeamNotice(
          open: window.open,
          text: window.open
              ? '${AppStrings.t('team_points_open')} ${window.daysLeft}'
              : '${AppStrings.t('team_points_closed')} ${window.nextOpens ?? ''}',
        ),
        const SizedBox(height: 14),
        for (final m in data.members)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TeamCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  TeamAvatar(m.displayName, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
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
                  ),
                  SizedBox(
                    width: 104,
                    child: TextField(
                      controller: _controllers[m.id],
                      enabled: window.open && !_saving,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: AppStrings.t('team_points_hint'),
                        isDense: true,
                        filled: true,
                        fillColor: TeamTheme.neutralSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: QuizColors.purple,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_error!, style: const TextStyle(color: TeamTheme.bad)),
          ),
        if (_failed)
          TextButton(
            onPressed: _load,
            child: Text(AppStrings.t('team_load_failed')),
          ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: window.open && !_saving ? _save : null,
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
              : Text(AppStrings.t('team_save_points')),
        ),
      ],
    );
  }
}
