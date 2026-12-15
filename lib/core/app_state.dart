import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import 'strings.dart';

/// Signed-in session, current profile and language. One instance for the whole app.
class AppState extends ChangeNotifier {
  AppState({FlutterSecureStorage? storage, this.httpClient}) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  /// Only set in tests and the screenshot run; the app uses a normal client.
  final http.Client? httpClient;
  static const _tokenKey = 'hm_session_token';
  static const _langKey = 'hm_lang';

  late final ApiClient api = ApiClient(client: httpClient, onUnauthorized: _onUnauthorized);

  String lang = 'si';
  Profile? profile;
  bool ready = false;
  bool sessionExpired = false;

  bool get signedIn => api.token != null && profile != null;

  /// Reads the saved token and language, then loads the profile.
  Future<void> bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      lang = prefs.getString(_langKey) ?? 'si';
      final token = await _storage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) {
        api.token = token;
        try {
          profile = await api.myProfile();
          unawaited(api.logActivity());
        } on ApiException catch (e) {
          if (e.isUnauthorized) await _clear();
          // Offline: keep the token, the home screen will retry.
        }
      }
    } finally {
      ready = true;
      notifyListeners();
    }
  }

  Future<void> signIn(String identifier, String password) async {
    final token = await api.login(identifier, password);
    api.token = token;
    profile = await api.myProfile();
    await _storage.write(key: _tokenKey, value: token);
    sessionExpired = false;
    unawaited(api.logActivity());
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    profile = await api.myProfile();
    notifyListeners();
  }

  Future<void> signOut() async {
    await api.logout();
    await _clear();
    notifyListeners();
  }

  Future<void> setLang(String value) async {
    lang = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, value);
  }

  String t(String key, [Map<String, Object?> args = const {}]) {
    var s = kStrings[lang]?[key] ?? kStrings['en']?[key] ?? key;
    args.forEach((k, v) => s = s.replaceAll('{$k}', '${v ?? ''}'));
    return s;
  }

  Future<void> _clear() async {
    api.token = null;
    profile = null;
    await _storage.delete(key: _tokenKey);
  }

  void _onUnauthorized() {
    if (api.token == null) return;
    sessionExpired = true;
    _clear().then((_) => notifyListeners());
  }
}

/// Makes [AppState] reachable from any widget: `context.app`, `context.t('key')`.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope).notifier!;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);
  AppState get appRead => AppScope.read(this);
  String t(String key, [Map<String, Object?> args = const {}]) => AppScope.of(this).t(key, args);
}
