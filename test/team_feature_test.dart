import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quizs/l10n/app_strings.dart';
import 'package:quizs/screens/home_screen.dart';
import 'package:quizs/screens/profile_screen.dart';
import 'package:quizs/screens/team_member_screen.dart';
import 'package:quizs/screens/team_points_screen.dart';
import 'package:quizs/screens/team_screen.dart';
import 'package:quizs/services/api_client.dart';
import 'package:quizs/services/team_service.dart';

class _FakeTeamBackend {
  _FakeTeamBackend({required this.enabled, this.windowOpen = false});

  final bool enabled;
  final bool windowOpen;
  final members = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'Rahul Kumar',
      'phone': '9876543210',
      'email': 'rahul@example.com',
      'qualification': 'B.Tech',
      'gender': 'male',
      'attendance_percent': 90,
      'points': 120,
    },
  ];
  final addedBodies = <Map<String, dynamic>>[];
  final attendanceBodies = <Map<String, dynamic>>[];
  final pointsBodies = <Map<String, dynamic>>[];

  Map<String, dynamic> get _window => {
    'open': windowOpen,
    'start_day': 20,
    'end_day': 24,
    'days_left': windowOpen ? 3 : 0,
    'next_opens': windowOpen ? null : '2026-12-20',
  };

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path.replaceFirst('/api', '');
    http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );
    final method = request.method;

    if (path == '/team' && method == 'GET') {
      return json({
        'success': true,
        'enabled': enabled,
        'members': enabled ? members : [],
      });
    }
    if (path == '/team/dashboard' && method == 'GET') {
      return json({
        'success': true,
        'period': request.url.queryParameters['period'] ?? 'this_month',
        'summary': {
          'members': members.length,
          'attendance_percent': 82,
          'total_points': 310,
          'average_points': 77.5,
        },
        'members': members,
        'series': [
          for (final (i, l) in [
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec',
          ].indexed)
            {
              'month': '2026-${i + 7}',
              'label': l,
              'points': (i + 1) * 20,
              'attendance_percent': 70,
            },
        ],
        'points_window': _window,
      });
    }
    if (path == '/team' && method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      addedBodies.add(body);
      final member = {
        'id': 2,
        ...body,
        'attendance_percent': null,
        'points': 0,
      };
      members.add(member);
      return json({'success': true, 'member': member}, 201);
    }
    if (path == '/team/points' && method == 'POST') {
      pointsBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return json({'success': true});
    }
    final attendance = RegExp(r'^/team/(\d+)/attendance$').firstMatch(path);
    if (attendance != null && method == 'POST') {
      attendanceBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return json({'success': true});
    }
    final member = RegExp(r'^/team/(\d+)$').firstMatch(path);
    if (member != null && method == 'GET') {
      return json({
        'success': true,
        'year': int.parse(request.url.queryParameters['year']!),
        'month': int.parse(request.url.queryParameters['month']!),
        'days': <String, String>{},
        'attendance_percent': 90,
        'points': 120,
        'points_window': _window,
      });
    }
    if (member != null && method == 'DELETE') {
      members.removeWhere((m) => '${m['id']}' == member.group(1));
      return json({'success': true});
    }
    return json({'message': 'not stubbed: $method $path'}, 404);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    ApiClient.instance.setToken('test-token');
    AppLanguage.instance.setLanguage(AppLanguageType.english);
  });

  tearDown(() {
    ApiClient.instance.setToken(null);
    ApiClient.instance.debugClient = http.Client();
  });

  _FakeTeamBackend useBackend(_FakeTeamBackend backend) {
    ApiClient.instance.debugClient = MockClient(backend.handle);
    return backend;
  }

  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets(
    'Profile shows the My Team tile only when the feature is enabled',
    (tester) async {
      useBackend(_FakeTeamBackend(enabled: true));
      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('My Team'), findsOneWidget);

      useBackend(_FakeTeamBackend(enabled: false));
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('My Team'), findsNothing);
    },
  );

  testWidgets('Team screen shows the dashboard summary, chart and members', (
    tester,
  ) async {
    tallScreen(tester);
    useBackend(_FakeTeamBackend(enabled: true));
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    expect(find.text('This month'), findsOneWidget);
    expect(find.text('82%'), findsWidgets);
    expect(find.text('310'), findsOneWidget);
    expect(find.text('77.5'), findsOneWidget);
    expect(find.text('Points – last 6 months'), findsOneWidget);
    expect(find.text('Rahul Kumar'), findsOneWidget);
    expect(find.text('120 pts'), findsOneWidget);
  });

  testWidgets('Period dropdown offers day, week and custom ranges', (
    tester,
  ) async {
    tallScreen(tester);
    useBackend(_FakeTeamBackend(enabled: true));
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    for (final label in [
      'Today',
      'Yesterday',
      'Last 7 days',
      'Previous month'.replaceFirst('Previous', 'Last'),
      'This year',
      'Custom range',
    ]) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('Points banner explains the 20th-24th window when closed', (
    tester,
  ) async {
    tallScreen(tester);
    useBackend(_FakeTeamBackend(enabled: true, windowOpen: false));
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('between the 20th and 24th'), findsOneWidget);
    expect(find.text('Add points'), findsNothing);
  });

  testWidgets('Add points button appears when the window is open and saves', (
    tester,
  ) async {
    tallScreen(tester);
    final backend = useBackend(
      _FakeTeamBackend(enabled: true, windowOpen: true),
    );
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add points'));
    await tester.pumpAndSettle();
    expect(find.byType(TeamPointsScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), '150');
    await tester.tap(find.text('Save points'));
    await tester.pumpAndSettle();

    expect(backend.pointsBodies.single, {
      'points': [
        {'member_id': 1, 'points': 150},
      ],
    });
    expect(find.byType(TeamPointsScreen), findsNothing);
  });

  testWidgets('Points screen is read-only while the window is closed', (
    tester,
  ) async {
    useBackend(_FakeTeamBackend(enabled: true, windowOpen: false));
    await tester.pumpWidget(const MaterialApp(home: TeamPointsScreen()));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('New member form requires a name and sends all five fields', (
    tester,
  ) async {
    tallScreen(tester);
    final backend = useBackend(_FakeTeamBackend(enabled: true));
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('New Member'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('This field is required'), findsNWidgets(2));
    expect(backend.addedBodies, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Priya Singh');
    await tester.enterText(fields.at(1), '9123456789');
    await tester.enterText(fields.at(2), 'priya@example.com');
    await tester.enterText(fields.at(3), 'B.A.');
    await tester.tap(find.text('Female'));
    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();

    expect(backend.addedBodies.single, {
      'name': 'Priya Singh',
      'phone': '9123456789',
      'email': 'priya@example.com',
      'qualification': 'B.A.',
      'gender': 'female',
    });
    expect(find.text('Priya Singh'), findsOneWidget);
  });

  testWidgets('Member screen marks today present and absent', (tester) async {
    tallScreen(tester);
    final backend = useBackend(_FakeTeamBackend(enabled: true));
    final member = TeamMember.fromJson(backend.members.first);
    await tester.pumpWidget(
      MaterialApp(home: TeamMemberScreen(member: member)),
    );
    await tester.pumpAndSettle();

    final today = TeamService.dateKey(DateTime.now());
    expect(find.text('Mark attendance for $today'), findsOneWidget);

    await tester.tap(find.text('Present'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Absent'));
    await tester.pumpAndSettle();

    expect(backend.attendanceBodies, [
      {'date': today, 'status': 'present'},
      {'date': today, 'status': 'absent'},
    ]);
  });

  testWidgets('Member screen cannot move into a future month', (tester) async {
    final backend = useBackend(_FakeTeamBackend(enabled: true));
    final member = TeamMember.fromJson(backend.members.first);
    await tester.pumpWidget(
      MaterialApp(home: TeamMemberScreen(member: member)),
    );
    await tester.pumpAndSettle();

    final next = find.widgetWithIcon(IconButton, Icons.chevron_right_rounded);
    expect(tester.widget<IconButton>(next).onPressed, isNull);
  });

  testWidgets('Member screen removes the member after confirming', (
    tester,
  ) async {
    tallScreen(tester);
    final backend = useBackend(_FakeTeamBackend(enabled: true));
    final member = TeamMember.fromJson(backend.members.first);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TeamMemberScreen(member: member),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove member').last);
    await tester.pumpAndSettle();

    expect(backend.members, isEmpty);
    expect(find.byType(TeamMemberScreen), findsNothing);
  });

  testWidgets('Home shows the Silencio AI card below the offer cards', (
    tester,
  ) async {
    tallScreen(tester);
    useBackend(_FakeTeamBackend(enabled: false));
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Silencio AI'), findsOneWidget);
    expect(find.text('Join Silencio AI'), findsOneWidget);
  });
}
