# HM Maths — student app

A native Flutter app for HM Maths students. It talks to the same backend as
[hasithamathx.lk](https://hasithamathx.lk) (`hm-maths-lms-v2`), with the same account, data and access rules.
No web views: every screen is built in Flutter.

## What's in it

- **Sign in** with mobile number, 8-digit Student ID or e-mail. Session kept in the phone's secure storage.
- **Home**: greeting, student ID card, next live class (join button once it opens), quick links, latest notices.
- **Classes**: enrolled classes, lessons by month, recordings, tutes and live links.
- **Recordings** play inside the app (native player, ±10s, double-tap seek, fullscreen, moving watermark).
- **Tutes and papers** open inside the app (PDF viewer with pinch zoom, images too).
- **Exams**: MCQ exams with a server-synced timer, answers saved on the phone while you work, question map,
  auto-submit at the deadline, results, answer review and leaderboard. Structured exams open on the website.
- **Papers**: marks, %, island rank, remarks, paper and answer downloads (with the same lock rules as the site).
- **Notifications and notices**, with mark-all-read.
- **Profile**: student details, Sinhala / English switch, help on WhatsApp, sign out.
- Theme colour `#2563EB`, Inter font, smooth page and list animations.

Not in the app (use the website): registration, payments / bank slips, the shop, structured-exam uploads.

## Screenshots

Rendered with sample data (`flutter test --update-goldens screenshots/app_screens_test.dart`), not real students.

| | | |
|---|---|---|
| ![Sign in](screenshots/out/01-sign-in.png) | ![Home](screenshots/out/02-home.png) | ![Classes](screenshots/out/03-classes.png) |
| ![Lessons](screenshots/out/04-class-lessons.png) | ![Exams](screenshots/out/05-exams.png) | ![Papers](screenshots/out/06-papers.png) |
| ![Exam](screenshots/out/07-exam.png) | ![Result](screenshots/out/08-result.png) | ![Leaderboard](screenshots/out/09-leaderboard.png) |
| ![Notifications](screenshots/out/10-notifications.png) | ![Profile](screenshots/out/11-profile.png) | |

## The website needs one new file

Students can only sign in once the website has the student sign-in route. See [`backend/README.md`](backend/README.md):
copy one file into `hm-maths-lms-v2` and deploy. No database change.

## Build

```bash
flutter pub get
flutter run                     # debug on a phone or emulator
flutter build apk --release     # APK in build/app/outputs/flutter-apk/
```

Optional build settings:

| Setting | Default | |
|---|---|---|
| `--dart-define=HM_BASE_URL=...` | `https://hasithamathx.lk` | Website the app talks to |
| `--dart-define=HM_YOUTUBE_FALLBACK=true` | `false` | Offer "open in YouTube" when a recording can't play in the app |

### APK from GitHub

Every push to `main` builds an APK with GitHub Actions (`.github/workflows/build-apk.yml`) and publishes it
under **Releases**. To sign it with your own key (so new versions install over old ones), add the repository
secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.
Without them the APK is signed with a throwaway debug key.

## Code map

```
lib/
  api/        HTTP client, data models, LMS queries (PostgREST + RPCs)
  core/       config, theme, Sinhala/English strings, app state, formatting
  widgets/    shared UI (buttons, cards, loaders, animations)
  screens/    login, home, classes, video, PDF, tests, exams, notifications, profile
backend/      the one website file the app needs
```

Inter font: SIL Open Font License (`assets/fonts/Inter-LICENSE.txt`).
