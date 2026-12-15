/// App-wide settings. Override at build time, e.g.
/// `flutter build apk --dart-define=HM_BASE_URL=https://staging.example.lk`.
class AppConfig {
  AppConfig._();

  /// The HM Maths LMS website the app talks to (same server, same database, same rules).
  static const String baseUrl = String.fromEnvironment(
    'HM_BASE_URL',
    defaultValue: 'https://hasithamathx.lk',
  );

  /// Name of the session cookie the website uses (src/lib/db/jwt.ts → SESSION_COOKIE).
  static const String sessionCookie = 'hm_session';

  /// Live links unlock this many minutes before a session (src/lib/constants.ts).
  static const int liveUnlockMinutes = 20;
  static const int liveGraceMinutes = 30;
  static const int liveDefaultMinutes = 180;

  /// When a recording can't be streamed inside the app, may the student open it in the
  /// YouTube app instead? Off by default: the website keeps recordings inside its own
  /// watermarked player, and so does this app.
  static const bool allowYoutubeFallback = bool.fromEnvironment(
    'HM_YOUTUBE_FALLBACK',
    defaultValue: false,
  );

  /// WhatsApp number for "Forgot password?" (contact.whatsapp in src/content/site.json). Empty hides the button.
  static const String whatsappNumber = String.fromEnvironment('HM_WHATSAPP', defaultValue: '94703399339');
}
