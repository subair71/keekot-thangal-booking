# Complete Keekkott redesign

Visual reference: `Keekkott_Complete_Redesign_Review.pdf` (20 pages, 17 boards).
Branch: `feature/keekkott-complete-redesign`.

The existing Flutter application now uses shared forest/ivory/gold tokens, bundled
Playfair Display and Plus Jakarta Sans fonts, the official logo and Maqam artwork,
responsive public navigation, a permission-aware desktop staff sidebar, and mobile
staff navigation. The full brand name is preserved.

## Page and workflow coverage

| Area | Implemented surfaces |
| --- | --- |
| Public | Home, booking entry, gatherings, Maqam introduction, videos, guidance, FAQs, footer, full-screen navigation, language selection |
| Visitor authentication | Phone and SMS consent, OTP, resend countdown, validation |
| Booking | Date, periods/time slots, visitor count, hold, required visitor details, confirmation, success, booking details and QR pass |
| Visitor account | My bookings, upcoming/past/cancelled filters, cancellation dialog, notifications and optional browser reminders |
| Information | Visitor information, standalone visitor guide, contact form, access denied and missing page |
| Administrator | Username/password login, dashboard, booking management, Excel/PDF export dialog, slots/closures, date hours, notice editor, settings, pass check and explicit admission |
| Staff management | Khadim accounts, add/edit/delete confirmation, assignments/reassignment, staff availability and schedules |
| Khadim | Phone/six-digit password login, assigned visits, start/complete actions, assisted booking, self-availability and permission-controlled tools |

Existing aliases are retained, including `/auth`, `/khadim-login`,
`/book/select-slot`, `/booking/:id`, `/book/success/:id` and `/pass/:id`.
Date hours, export, reassignment and confirmations remain panels/dialogs within
their existing routes.

## Local preview with isolated data

Use Flutter 3.47.4 (the repository CI version):

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome -t tool/design_preview.dart
```

The preview renders the production widgets and router using in-memory repository
overrides. It never initializes Firebase. The top banner identifies the isolated
preview and provides guest/visitor/admin/khadim role selection. Phone verification
and staff sign-in accept `123456` in this preview only. Changes reset on reload.
Contact submissions stay in memory; push delivery and real SMS are not simulated
as delivered. Production `lib/main.dart` cannot select these overrides.

For a static local preview build:

```sh
flutter build web --no-wasm-dry-run -t tool/design_preview.dart --output build/preview
```

Serve that directory with your normal local static-server workflow. The managed
review environment uses its existing preview service. Nothing is published.

## Validation and screenshot reproduction

```sh
dart run build_runner build
dart format --output=none --set-exit-if-changed lib test tool/design_preview.dart tool/preview
flutter analyze
flutter test --coverage
flutter test --dart-define=CAPTURE_QA=true test/redesign_review_test.dart --name ' at (390|1440)'
npm ci --prefix functions
npm test --prefix functions
node functions/node_modules/firebase-tools/lib/bin/firebase.js emulators:exec --only firestore,auth --project demo-keekot-thangal 'npm --prefix functions run test:emulator'
flutter build web --release --dart-define-from-file=config/development.json
```

`test/redesign_review_test.dart` audits 26 route views at 320, 375, 390, 430,
768, 1024, 1440 and 1920 logical pixels, scrolls every vertical viewport, and
checks the key dialogs at 390 and 1440. With `CAPTURE_QA=true`, it writes actual
Flutter renders into `build/qa/final_*.png`, including scroll continuations.
Fixture banners and fictional records are intentionally visible in review images;
they are not production data or UI captions.

## Preserved contracts and review limits

Firebase rules, callable contracts, deployment workflows and persistent models are
unchanged. The existing services still enforce visitor identity, creator identity,
daily limits, configured slot duration/capacity/hours, holds, duplicate protection,
role guards, staff scheduling conflicts and duplicate admission. Pass checking now
clearly precedes explicit entry confirmation. Optional notification consent remains
optional. Malayalam, large text, keyboard layouts and reduced motion retain their
existing support.

The local fixture review cannot verify real SMS delivery, production Firebase/App
Check credentials, browser push delivery or physical-camera scanning. Release review
should exercise those integrations in the existing non-production environment and
check iOS Safari on a device. Real bookings were not used for UI testing.

No production deployment or merge is part of this branch.

## Completed validation — 12 November 2026

- Flutter analysis: no issues; formatting check: 120 files, no changes.
- Flutter suite with coverage and screenshot capture: 525 tests passed.
- After the web focus fix: 54 navigation, widget and role-navigation checks passed.
- Firebase Functions unit suite (Node 22): 36 tests passed.
- Firestore/Auth emulator suite (Java 21, demo project): 28 tests passed.
- Dependency lockfile and code generation checks passed.
- Production and isolated-preview web release builds passed.
- 26 route views audited at all eight requested widths; nine dialog/form states
  audited on desktop and mobile. 140 PNGs include scroll continuations.
- Screenshot review PDF: 35 desktop/mobile comparison pages.
- Browser review uses only in-memory records. Web focus traversal follows logical
  widget order, including after a dialog closes, without querying unlaid-out boxes.

The review package is delivered separately from the source branch; generated
screenshots, build outputs, development Firebase configuration and emulator logs
are not committed.
