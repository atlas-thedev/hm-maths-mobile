import 'package:flutter_test/flutter_test.dart';
import 'package:hm_maths/core/app_state.dart';
import 'package:hm_maths/core/theme.dart';
import 'package:hm_maths/screens/login_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Login asks for both fields and switches language', (tester) async {
    final state = AppState()..ready = true;
    await tester.pumpWidget(AppScope(
      state: state,
      child: MaterialApp(theme: buildTheme(), home: const LoginScreen()),
    ));
    await tester.pump(const Duration(seconds: 1));

    // Sinhala by default, like the website.
    expect(find.text(kTestT('si', 'login')), findsOneWidget);

    await tester.ensureVisible(find.text(kTestT('si', 'login')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(kTestT('si', 'login')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(kTestT('si', 'fillBoth')), findsOneWidget);

    await tester.ensureVisible(find.text('EN'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('EN'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Welcome back'), findsOneWidget);
  });
}

String kTestT(String lang, String key) => (AppState()..lang = lang).t(key);
