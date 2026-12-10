import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/api_client.dart';
import '../services/team_service.dart';
import '../widgets/design_widgets.dart';

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  List<TeamMember> _members = const [];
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
      final state = await TeamService.instance.fetch();
      if (!mounted) return;
      setState(() {
        _members = state.members;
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
    if (added != null && mounted) {
      setState(() => _members = [added, ..._members]);
    }
  }

  Future<void> _remove(TeamMember member) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await TeamService.instance.remove(member.id);
      if (mounted) {
        setState(() => _members = _members.where((m) => m.id != member.id).toList());
      }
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
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) {
      return Center(
        child: TextButton(
          onPressed: _load,
          child: Text(AppStrings.t('team_load_failed')),
        ),
      );
    }
    if (_members.isEmpty) {
      return Center(child: Text(AppStrings.t('team_empty')));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: _members.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final m = _members[i];
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F3FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x0C6703BF)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      m.email,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${m.phone} · ${m.qualification} · ${AppStrings.t('gender_${m.gender}')}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _remove(m),
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
              ),
            ],
          ),
        );
      },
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
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _qualification = TextEditingController();
  String _gender = 'male';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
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
