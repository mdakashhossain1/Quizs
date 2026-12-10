import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quizs/l10n/app_strings.dart';
import 'package:quizs/screens/home_screen.dart';
import 'package:quizs/screens/offerwall_screen.dart';
import 'package:quizs/services/api_client.dart';
import 'package:quizs/widgets/quiz_bottom_nav.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    ApiClient.instance.setToken('test-token');
    AppLanguage.instance.setLanguage(AppLanguageType.english);
  });

  tearDown(() {
    ApiClient.instance.setToken(null);
    ApiClient.instance.debugClient = http.Client();
    AppLanguage.instance.setLanguage(AppLanguageType.english);
  });

  testWidgets('offers PubScale and 2Captcha only', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OfferwallScreen()));
    expect(find.text('2Captcha'), findsOneWidget);
    expect(find.text('Tapjoy'), findsNothing);
  });

  for (final language in AppLanguageType.values) {
    testWidgets('bottom tab opens Offerwall without scrolling in $language', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      AppLanguage.instance.setLanguage(language);
      ApiClient.instance.debugClient = MockClient(
        (_) async => http.Response('{}', 200),
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const HomeScreen(),
          routes: {
            '/offerwall': (_) =>
                const Scaffold(body: Text('Offerwall destination')),
          },
        ),
      );
      await tester.pumpAndSettle();
      final tab = find.descendant(
        of: find.byType(QuizBottomNav),
        matching: find.byTooltip(AppStrings.t('offerwall')),
      );
      expect(tab, findsOneWidget);
      expect(find.text('Explore available offers'), findsNothing);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(find.text('Offerwall destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
