# Boundless Connect

A Flutter app for Boundless Church, built from the uploaded three-sprint backlog, requirements, UML, HTML prototype, brand guide and business plans. Includes generated iOS, Android and web projects. The original backlog controls scope: staff use Firebase Console rather than a custom dashboard.

## Open and run

The project was checked with Flutter **3.35.7 / Dart 3.9.2**. Install Flutter and the platform tools once on your Mac. Then unzip this project and open the `boundless_connect_flutter` folder in VS Code or Android Studio.

```bash
flutter pub get
flutter run
```

No `flutter create` step is needed. `SETUP_AND_RUN.command` also installs packages, analyzes, tests and launches the app. VS Code launch configurations include Device demo and Firebase modes.

The download also includes a compiled web copy in `preview/`. Double-click `OPEN_WEB_PREVIEW.command` on Mac to try it in a browser without installing Flutter (Python 3 must be available). It uses the same Flutter UI and device-demo storage. This is a browser preview, not an installable iPhone package.

For iOS on Mac:

```bash
flutter pub get
cd ios
pod install
open Runner.xcworkspace
```

Choose a simulator in Xcode or Flutter. For a physical iPhone, select your Apple signing team in Runner's Signing & Capabilities. Minimum targets: iOS 15 and Android 7 / API 24. Android Studio can open the root Flutter folder; the Android native project is in `android/`.

## Implemented behavior

- Home: official logo, brand colors, bundled worship photograph, service times, announcements, quick actions and refresh.
- Events: upcoming list, detail view, registration links, Android calendar insertion, iOS event editor with a reminder, Google Calendar fallback on web.
- Messages: verified sermon videos, embedded YouTube playback, external-player fallback, channel archive and livestream link.
- Plan a Visit: service times, address, map directions, welcome-team form, existing church connection card.
- Engagement: private/shared prayer form, Life Groups directory, Growth Track, baptism, Dream Team, Boundless Kids and Pushpay giving.
- Settings: persisted English/Spanish choice, broadcast notification permission and topic subscription in connected mobile mode, privacy notice, deletion-request form and staff sign-in.
- Data: local demo persistence and clearing; Firebase initialization, live published content loading, authenticated form writes, server acknowledgments, validation and duplicate-safe retries.
- Security: validated submission schemas, pastoral-only private-prayer reads, staff-only shared-request/visit/deletion review, role escalation prevention and storage rules.
- Automation: Flutter tests, emulator security tests, CI jobs, seed and role tools, platform icon generation and launch configurations.

## Device demo and connected mode

The default app runs immediately with bundled content and a visible device-demo banner. Forms save only on that device and say so. Use sample information; demo storage is not intended for sensitive personal data. Clear demo data in Settings.

The bundled event is explicitly a sample for exercising event details and calendar actions. Real sermons, church address, service times, group directory, donation provider and connection-card URLs came from the website the user supplied. They are not a guarantee of future schedules.

Connected mode is already wired into the same screens. The project owner must register the app with their Firebase project; no Firebase project was available in this session.

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --out=lib/firebase_options.dart
firebase deploy --only firestore:rules,firestore:indexes,storage --project YOUR_PROJECT_ID
flutter run --dart-define=USE_FIREBASE=true
```

Enable Anonymous and Email/Password providers in Firebase Authentication. Visitors use an anonymous identity for form creation; staff accounts are created by the project owner. An anonymous identity is not proof against abuse. Enable App Check enforcement and validate provider attestation on real devices before public release.

Publish the content document using the seed tool with your own local Application Default Credentials. The seed tool creates a new document and will not overwrite an existing one. It removes sample events. No credentials are included in this repository; do not commit a service-account file.

```bash
npm ci
npm run seed -- YOUR_PROJECT_ID
npm run claims -- YOUR_PROJECT_ID STAFF_AUTH_UID staff
npm run claims -- YOUR_PROJECT_ID PASTOR_AUTH_UID pastoral
```

See [Firebase schema and operations](docs/FIREBASE_SCHEMA.md). Staff edit `content/app` in Firebase Console. Native FCM requires the registered app and notification permission; iOS also needs APNs configuration and Push Notifications capability in Xcode. Staff can send notification messages to topic `boundless-broadcast` in Firebase Console. Web push is intentionally disabled; web is a testing/development target here.

## Verification

```bash
flutter analyze
flutter test
npm ci
npm run test:rules
flutter build web --release
flutter build apk --debug
# Mac only:
flutter build ios --simulator --no-codesign
```

The rules command uses a local demo Firebase project and never writes to a real project. See [verification and handoff](docs/IMPLEMENTATION_STATUS.md) for executed checks and unexecuted device checks.

## Release boundaries

The backend code is implemented, but no production Firebase project was connected or deployed. There is no signed IPA, store submission or staff IAM grant. Real push delivery, physical-device calendar behavior, volunteer usability, bilingual human review and the measured NFR targets still require the designated devices/accounts.

The supplied website did not expose a Kids check-in provider URL or an approved privacy-policy URL. Kids routes to the church team; a configurable check-in button is ready when the church publishes its URL. The app labels its bundled policy as a development notice. Replace it with the church-approved policy, retention schedule and contact details before release.

Member profiles, attendance, custom dashboards, volunteer scheduling, AI sermon search, Bible plans, appointments, multi-location and in-app payments remain out of scope under the supplied backlog.

## Files

`lib/src/screens/` owns UI. `lib/src/services/` owns persistence, settings, notifications and device actions. `assets/content.json` is the bilingual demo content and seed schema. `android/` and `ios/` contain native calendar handlers. No placeholder URL can trigger a fake registration, payment or notification confirmation.
# Boundless
