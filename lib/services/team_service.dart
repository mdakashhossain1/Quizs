import 'api_client.dart';

class TeamMember {
  const TeamMember({
    required this.id,
    required this.phone,
    required this.email,
    required this.qualification,
    required this.gender,
  });

  final int id;
  final String phone;
  final String email;
  final String qualification;
  final String gender;

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
    id: json['id'] as int,
    phone: json['phone'] as String? ?? '',
    email: json['email'] as String? ?? '',
    qualification: json['qualification'] as String? ?? '',
    gender: json['gender'] as String? ?? '',
  );
}

class TeamState {
  const TeamState({required this.enabled, required this.members});

  final bool enabled;
  final List<TeamMember> members;

  static const disabled = TeamState(enabled: false, members: []);
}

class TeamService {
  TeamService._();
  static final TeamService instance = TeamService._();

  Future<TeamState> fetch() async {
    final data = await ApiClient.instance.get('/team');
    final members = (data['members'] as List? ?? const [])
        .map((m) => TeamMember.fromJson(m as Map<String, dynamic>))
        .toList();
    return TeamState(enabled: data['enabled'] == true, members: members);
  }

  Future<TeamMember> add({
    required String phone,
    required String email,
    required String qualification,
    required String gender,
  }) async {
    final data = await ApiClient.instance.post(
      '/team',
      body: {
        'phone': phone,
        'email': email,
        'qualification': qualification,
        'gender': gender,
      },
    );
    return TeamMember.fromJson(data['member'] as Map<String, dynamic>);
  }

  Future<void> remove(int id) => ApiClient.instance.delete('/team/$id');
}
