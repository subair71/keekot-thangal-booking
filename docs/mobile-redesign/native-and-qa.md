# Mobile development and review

The Flutter application uses its existing Firebase repositories and role checks on Android, iOS and web. The Android application ID and the iOS bundle identifier are `com.keekkottbungalow.maqam`. The phone layout uses the existing mobile platform and width checks. On this feature branch Nikah defaults to enabled. Passing `--dart-define=NIKAH_ENABLED=false` shows Coming Soon at the public entry. Server approval and contact-sharing checks apply to the enabled flow.

## Run locally

Use the Flutter version pinned by the repository CI. The Android runner uses JDK 21, Gradle 8.14.3, Android Gradle Plugin 8.11.1 and Kotlin 2.2.20. Follow the existing Firebase emulator instructions for the booking and authentication services. On an Android emulator, override `EMULATOR_HOST` with `10.0.2.2`. On a physical phone, supply the development machine’s reachable emulator address.

```sh
flutter pub get
flutter run -d chrome --dart-define-from-file=config/development.json
flutter run -d <device-id> --dart-define-from-file=config/development.json
```

## Native Firebase setup

Register the Android and iOS apps in the intended Firebase project. Pass their registered app IDs as `FIREBASE_ANDROID_APP_ID` and `FIREBASE_IOS_APP_ID`. Each platform can also receive its own `FIREBASE_APP_ID` in a per-platform config file. Use that project's API key, sender ID, project ID and storage bucket.

For Android phone verification, register the signing certificate fingerprints for the build being installed. Configure release signing before distributing the app. For iOS, select the signing team in Xcode, enable push notifications, provide the Firebase project's APNs credentials, and set `FIREBASE_AUTH_URL_SCHEME` to the encoded iOS application ID from Firebase Authentication. Set up App Check for the registered applications in the production Firebase project.

The native file-export actions open the system share sheet. Verify photo selection, camera permission, foreground notifications, background return after authentication, the physical keyboard and print/share destinations on the signed builds.

## Reproduce the review

The 80-panel checklist records the screen, route and state. The gallery test uses the actual Flutter widget tree, normal route guards and interactions with fixture repositories. Fixture accounts have explicit visitor, Khadim or admin permissions. The enabled Nikah fixture exercises moderation and contact sharing without changing the production launch flag.

```sh
flutter analyze
flutter test test/pdf_mobile_gallery_test.dart --dart-define=CAPTURE_QA=true
flutter test test/mobile_route_audit_test.dart
flutter run -d chrome -t tool/mobile_review.dart
```

The last command runs an isolated browser preview of visitor flows. The production entry point is `lib/main.dart`. The browser fixture uses local data and performs no production writes.

During this review, a separate barcode decoder successfully read the on-screen pass and the generated A4 output. The cancelled pass omits the active QR. Actual SMS delivery, the camera at the gate, App Check attestation, physical iOS Safari and signed release builds require staging devices and Firebase registrations.

## Mobile revision

The visitor menu, contact and enquiry pages, booking acknowledgement, compact dates and time slots, staff assignments, gate results, Nikah decisions and shared error states use separate mobile presentations. Published notices, consent and phone acknowledgement, cancellation eligibility, field validation and role checks are retained. The contact form opens from the location page via `/contact?view=enquiry`. On phones, the schedule editor opens `/admin/slots?view=hours` and enabled Nikah discovery opens `/nikah?view=filters`.

The gallery captures phone interiors at 390 × 710 logical pixels. V25 and A06 open the print and history previews through the corresponding download buttons. Each preview has a separate action to export the full A4 document. The 80-panel gallery pairs the original PDF with the implemented state or generated document. Captures use fixture data. The QR codes from the visitor pass and A4 file were independently decoded. The cancelled pass contains no usable QR. Flutter tests cover English and Malayalam, enlarged text, keyboard scrolling and 360, 390 and 430 dp layouts.

Review the comparisons before visual sign-off. The native status bar, real camera, SMS delivery, iOS Safari and operating-system sharing still need physical-device verification. The gallery includes framework-rendered staff and Nikah screens.
