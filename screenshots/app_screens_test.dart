// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the main screens with sample data and saves them as PNGs in screenshots/out/.
// Run:  flutter test --update-goldens screenshots/app_screens_test.dart
// Not part of the normal test run; nothing here talks to the real website.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hm_maths/api/lms_repository.dart';
import 'package:hm_maths/api/models.dart';
import 'package:hm_maths/core/app_state.dart';
import 'package:hm_maths/core/theme.dart';
import 'package:hm_maths/screens/classes_screen.dart';
import 'package:hm_maths/screens/exam_screens.dart';
import 'package:hm_maths/screens/home_shell.dart';
import 'package:hm_maths/screens/login_screen.dart';
import 'package:hm_maths/screens/notifications_screen.dart';
import 'package:hm_maths/screens/profile_screen.dart';
import 'package:hm_maths/screens/tests_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sample_data.dart';

Future<void> _loadFonts() async {
  final inter = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    inter.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
  }
  await inter.load();
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
  final icons = File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync();
  final iconLoader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icons.buffer)));
  await iconLoader.load();
}

http.Client _fakeServer() => MockClient((req) async {
      final body = route(req);
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});
    });

Future<void> _shoot(WidgetTester tester, String name, Widget screen, {String lang = 'en', int settleMs = 3000}) async {
  final state = AppState(httpClient: _fakeServer())
    ..ready = true
    ..lang = lang
    ..profile = Profile.fromJson(sampleProfile);
  state.api.token = sampleToken;
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(
    state: state,
    child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: Scaffold(body: screen)),
  ));
  for (var i = 0; i < settleMs ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  setUpAll(_loadFonts);

  testWidgets('01 sign in', (t) => _shoot(t, '01-sign-in', const LoginScreen()));
  testWidgets('02 home', (t) => _shoot(t, '02-home', const HomeShell()));
  testWidgets('03 classes', (t) => _shoot(t, '03-classes', const ClassesScreen()));
  testWidgets('04 class detail', (t) {
    final item = MyClass(cls: ClassRow.fromJson(sampleClasses[0]), paidMonths: [thisMonth], pendingMonths: [], free: false);
    return _shoot(t, '04-class-lessons', ClassDetailScreen(item: item, color: HM.primary, icon: Icons.functions));
  });
  testWidgets('05 exams', (t) => _shoot(t, '05-exams', const TestsScreen()));
  testWidgets('06 papers', (t) => _shoot(t, '06-papers', const TestsScreen(initialTab: 1)));
  testWidgets('07 exam', (t) => _shoot(
      t, '07-exam', ExamRunnerScreen(exam: Exam.fromJson(sampleExams[0]), start: ExamStart.fromJson(sampleStart()))));
  testWidgets('08 result', (t) =>
      _shoot(t, '08-result', ExamResultScreen(exam: Exam.fromJson(sampleExams[1]), score: 34, total: 40),
      settleMs: 9000));
  testWidgets('09 leaderboard', (t) => _shoot(t, '09-leaderboard', LeaderboardScreen(exam: Exam.fromJson(sampleExams[1]))));
  testWidgets('10 notifications', (t) => _shoot(t, '10-notifications', const NotificationsScreen()));
  testWidgets('11 profile', (t) => _shoot(t, '11-profile', const ProfileScreen()));
}
