import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quizs/l10n/app_strings.dart';
import 'package:quizs/screens/home_screen.dart';
import 'package:quizs/screens/profile_screen.dart';
import 'package:quizs/screens/team_screen.dart';
import 'package:quizs/services/api_client.dart';

class _FakeTeamBackend {
  _FakeTeamBackend({required this.enabled});

  final bool enabled;
  final members = <Map<String, dynamic>>[
    {
      'id': 1,
      'phone': '9876543210',
      'email': 'rahul@example.com',
      'qualification': 'B.Tech',
      'gender': 'male',
    },
  ];
  final posted = <Map<String, dynamic>>[];

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

    if (path.endsWith('/team') && request.method == 'GET') {
      return json({
        'success': true,
        'enabled': enabled,
        'members': enabled ? members : [],
      });
    }
    if (path.endsWith('/team') && request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      posted.add(body);
      final member = {'id': 2, ...body};
      members.insert(0, member);
      return json({'success': true, 'member': member}, 201);
    }
    if (path.contains('/team/') && request.method == 'DELETE') {
      members.removeWhere((m) => '${m['id']}' == path.split('/').last);
      return json({'success': true});
    }
    return json({'message': 'not stubbed'}, 404);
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

  void useBackend(_FakeTeamBackend backend) {
    ApiClient.instance.debugClient = MockClient(backend.handle);
  }

  testWidgets('Profile shows the My Team tile only when the feature is enabled', (
    tester,
  ) async {
    useBackend(_FakeTeamBackend(enabled: true));
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('My Team'), findsOneWidget);

    useBackend(_FakeTeamBackend(enabled: false));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('My Team'), findsNothing);
  });

  testWidgets('Team screen lists members and adds a new one', (tester) async {
    final backend = _FakeTeamBackend(enabled: true);
    useBackend(backend);
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    expect(find.text('rahul@example.com'), findsOneWidget);

    await tester.tap(find.text('New Member'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('This field is required'), findsOneWidget);
    expect(backend.posted, isEmpty);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '9123456789');
    await tester.enterText(fields.at(1), 'priya@example.com');
    await tester.enterText(fields.at(2), 'B.A.');
    await tester.tap(find.text('Female'));
    await tester.tap(find.text('Add Member'));
    await tester.pumpAndSettle();

    expect(backend.posted.single, {
      'phone': '9123456789',
      'email': 'priya@example.com',
      'qualification': 'B.A.',
      'gender': 'female',
    });
    expect(find.text('priya@example.com'), findsOneWidget);
    expect(find.text('rahul@example.com'), findsOneWidget);
  });

  testWidgets('Team screen removes a member', (tester) async {
    final backend = _FakeTeamBackend(enabled: true);
    useBackend(backend);
    await tester.pumpWidget(const MaterialApp(home: TeamScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();

    expect(find.text('rahul@example.com'), findsNothing);
    expect(find.text('No team members yet.'), findsOneWidget);
  });

  testWidgets('Home shows the Silencio AI card below the offer cards', (
    tester,
  ) async {
    useBackend(_FakeTeamBackend(enabled: false));
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Silencio AI'), findsOneWidget);
    expect(find.text('Join Silencio AI'), findsOneWidget);
  });
}
