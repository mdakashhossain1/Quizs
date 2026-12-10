import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';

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
      messenger.showSnackBar(SnackBar(content: Text(AppStrings.t('team_points_saved'))));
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
    backgroundColor: const Color(0xFFFCFAFE),
    appBar: AppBar(
      backgroundColor: QuizColors.darkPurple,
      foregroundColor: Colors.white,
      title: Text(
        AppStrings.t('team_add_points'),
        style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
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
    final window = data.pointsWindow;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: window.open ? const Color(0xFFE8F7EE) : const Color(0xFFFFF6E0),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            window.open
                ? '${AppStrings.t('team_points_open')} ${window.daysLeft}'
                : '${AppStrings.t('team_points_closed')} ${window.nextOpens ?? ''}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        const SizedBox(height: 12),
        for (final m in data.members)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    m.displayName,
                    style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _controllers[m.id],
                    enabled: window.open && !_saving,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: AppStrings.t('team_points_hint'),
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ),
        if (_failed)
          TextButton(onPressed: _load, child: Text(AppStrings.t('team_load_failed'))),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: window.open && !_saving ? _save : null,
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
              : Text(AppStrings.t('team_save_points')),
        ),
      ],
    );
  }
}
