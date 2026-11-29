# Verification and team handoff

This update replaces the earlier mostly simulated UI with a shared repository architecture, real provider links, device-persisted demo forms, server-acknowledged Firebase form writes, validation, failure states and retry handling. Native iOS/Android runners are generated and included.

## Executed in this workspace

- Flutter 3.35.7 / Dart 3.9.2 installed in the temporary build environment.
- `flutter pub get` resolved and `pubspec.lock` is included.
- `flutter analyze`: no issues found.
- `flutter test`: 11 tests passed (navigation, Spanish persistence, prayer privacy/local persistence, empty validation, save failure/retry, calendar delegation, deletion persistence, small phone/large text, content parsing, secure URLs and data clearing).
- `npm run test:rules`: 20 Firestore emulator tests passed.
- `flutter build web --release`: successful.
- Generated native iOS and Android projects, including native calendar handlers; iOS build cannot execute on this Linux host.
- Android APK build attempted after installing the Android SDK. Gradle's remote Kotlin plugin could not be resolved in this network environment, so no APK was produced. The native source and CI build job are included.
- Chrome visual testing was blocked by the container's socket restrictions. Flutter-engine render checks are used instead; browser runtime compatibility is not claimed from compilation alone.

Native phone, notifications, media playback and store signing are distinct from the automated Dart/emulator checks. A generated runner or passing widget test does not demonstrate a signed phone build.

## Requirements mapping

| Requirements | Implementation | Remaining external verification |
| --- | --- | --- |
| FR-01–02 | Branded shell, home, published content document, refresh/error state | Publish church-owned live content |
| FR-03 | YouTube sermon player, channel archive, live link | Verify playback and stream schedule on target phones |
| FR-04–05 | Event list/detail, secure registration link, native calendar handler | Verify native save/reminder UI on iOS and Android |
| FR-06 | Service schedule, map, visitor form, connection card | Review welcome-team inbox procedure |
| FR-07 | EN/ES shell, forms, content and persisted choice | Bilingual human review |
| FR-08 | Pushpay external giving | Church approval of provider URL |
| FR-09 | Permission, topic opt-in/out, foreground notices, tap routing | Registered Firebase app/APNs and real delivery |
| FR-10–11 | Private/shared submission, pastoral access rules | Restrict Console IAM to appropriate pastoral administrators |
| FR-12 | Groups, Growth Track, baptism, Dream Team detail pages and links | Review current church registration pages |
| FR-13 | Kids information, configurable external check-in link | Supply existing check-in provider URL; website only exposed contact |
| FR-14/16 | Staff Auth/claims, Console workflow, rules/seed tools | Project owner registers staff and assigns Console IAM |
| FR-15 | Development privacy notice and deletion-review requests | Publish approved policy and retention/deletion process |

## Account-dependent finish

The code is ready for the project owner to connect Firebase with the FlutterFire CLI. No production project, Apple team, APNs key, Android release keystore or official Kids check-in URL was supplied. No private account, paid service, external deployment or store submission was created during this build.

The CI workflow checks Dart, rules and web/Android builds on Linux and adds an unsigned iOS simulator build on macOS. CI has been authored but not executed by GitHub in this session.

Measured performance (50 runs), 100-session stability, 30-day availability, 100-user load, volunteer task completion, bilingual review and device compatibility acceptance from the 18 NFRs still require their specified pilots; they are not inferred from unit tests.
