import 'api_client.dart';

class TeamMember {
  const TeamMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.qualification,
    required this.gender,
    this.attendancePercent,
    this.points = 0,
  });

  final int id;
  final String name;
  final String phone;
  final String email;
  final String qualification;
  final String gender;
  final int? attendancePercent;
  final int points;

  String get displayName => name.isNotEmpty ? name : email;

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    email: json['email'] as String? ?? '',
    qualification: json['qualification'] as String? ?? '',
    gender: json['gender'] as String? ?? '',
    attendancePercent: json['attendance_percent'] as int?,
    points: json['points'] as int? ?? 0,
  );
}

class TeamState {
  const TeamState({required this.enabled, required this.members});

  final bool enabled;
  final List<TeamMember> members;
}

class TeamSummary {
  const TeamSummary({
    required this.members,
    required this.attendancePercent,
    required this.totalPoints,
    required this.averagePoints,
  });

  final int members;
  final int? attendancePercent;
  final int totalPoints;
  final double averagePoints;

  factory TeamSummary.fromJson(Map<String, dynamic> json) => TeamSummary(
    members: json['members'] as int? ?? 0,
    attendancePercent: json['attendance_percent'] as int?,
    totalPoints: json['total_points'] as int? ?? 0,
    averagePoints: (json['average_points'] as num? ?? 0).toDouble(),
  );
}

class TeamSeriesPoint {
  const TeamSeriesPoint({
    required this.label,
    required this.points,
    required this.attendancePercent,
  });

  final String label;
  final int points;
  final int attendancePercent;

  factory TeamSeriesPoint.fromJson(Map<String, dynamic> json) =>
      TeamSeriesPoint(
        label: json['label'] as String? ?? '',
        points: json['points'] as int? ?? 0,
        attendancePercent: json['attendance_percent'] as int? ?? 0,
      );
}

class PointsWindow {
  const PointsWindow({
    required this.open,
    required this.startDay,
    required this.endDay,
    required this.daysLeft,
    required this.nextOpens,
  });

  final bool open;
  final int startDay;
  final int endDay;
  final int daysLeft;
  final String? nextOpens;

  factory PointsWindow.fromJson(Map<String, dynamic> json) => PointsWindow(
    open: json['open'] == true,
    startDay: json['start_day'] as int? ?? 20,
    endDay: json['end_day'] as int? ?? 24,
    daysLeft: json['days_left'] as int? ?? 0,
    nextOpens: json['next_opens'] as String?,
  );
}

class TeamDashboard {
  const TeamDashboard({
    required this.period,
    required this.summary,
    required this.members,
    required this.series,
    required this.pointsWindow,
  });

  final String period;
  final TeamSummary summary;
  final List<TeamMember> members;
  final List<TeamSeriesPoint> series;
  final PointsWindow pointsWindow;

  factory TeamDashboard.fromJson(Map<String, dynamic> json) => TeamDashboard(
    period: json['period'] as String? ?? 'this_month',
    summary: TeamSummary.fromJson(
      json['summary'] as Map<String, dynamic>? ?? {},
    ),
    members: (json['members'] as List? ?? const [])
        .map((m) => TeamMember.fromJson(m as Map<String, dynamic>))
        .toList(),
    series: (json['series'] as List? ?? const [])
        .map((s) => TeamSeriesPoint.fromJson(s as Map<String, dynamic>))
        .toList(),
    pointsWindow: PointsWindow.fromJson(
      json['points_window'] as Map<String, dynamic>? ?? {},
    ),
  );
}

class MemberMonth {
  const MemberMonth({
    required this.year,
    required this.month,
    required this.days,
    required this.attendancePercent,
    required this.points,
    required this.pointsWindow,
  });

  final int year;
  final int month;
  final Map<String, String> days;
  final int? attendancePercent;
  final int points;
  final PointsWindow pointsWindow;

  factory MemberMonth.fromJson(Map<String, dynamic> json) => MemberMonth(
    year: json['year'] as int,
    month: json['month'] as int,
    days: json['days'] is Map
        ? (json['days'] as Map).map((k, v) => MapEntry('$k', '$v'))
        : const {},
    attendancePercent: json['attendance_percent'] as int?,
    points: json['points'] as int? ?? 0,
    pointsWindow: PointsWindow.fromJson(
      json['points_window'] as Map<String, dynamic>? ?? {},
    ),
  );
}

class TeamService {
  TeamService._();
  static final TeamService instance = TeamService._();

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<TeamState> fetch() async {
    final data = await ApiClient.instance.get('/team');
    final members = (data['members'] as List? ?? const [])
        .map((m) => TeamMember.fromJson(m as Map<String, dynamic>))
        .toList();
    return TeamState(enabled: data['enabled'] == true, members: members);
  }

  Future<TeamDashboard> dashboard(
    String period, {
    DateTime? from,
    DateTime? to,
  }) async {
    final range = period == 'custom' && from != null && to != null
        ? '&from=${dateKey(from)}&to=${dateKey(to)}'
        : '';
    final data = await ApiClient.instance.get(
      '/team/dashboard?period=$period$range',
    );
    return TeamDashboard.fromJson(data);
  }

  Future<TeamMember> add({
    required String name,
    required String phone,
    required String email,
    required String qualification,
    required String gender,
  }) async {
    final data = await ApiClient.instance.post(
      '/team',
      body: {
        'name': name,
        'phone': phone,
        'email': email,
        'qualification': qualification,
        'gender': gender,
      },
    );
    return TeamMember.fromJson(data['member'] as Map<String, dynamic>);
  }

  Future<void> remove(int id) => ApiClient.instance.delete('/team/$id');

  Future<MemberMonth> memberMonth(int id, int year, int month) async {
    final data = await ApiClient.instance.get(
      '/team/$id?year=$year&month=$month',
    );
    return MemberMonth.fromJson(data);
  }

  Future<void> markAttendance(int id, DateTime date, bool present) =>
      ApiClient.instance.post(
        '/team/$id/attendance',
        body: {'date': dateKey(date), 'status': present ? 'present' : 'absent'},
      );

  Future<void> savePoints(Map<int, int> pointsByMember) =>
      ApiClient.instance.post(
        '/team/points',
        body: {
          'points': [
            for (final e in pointsByMember.entries)
              {'member_id': e.key, 'points': e.value},
          ],
        },
      );
}
