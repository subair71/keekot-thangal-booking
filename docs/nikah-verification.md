# Nikah implementation verification

The current public release is a **coming-soon homepage**, with registration and
browsing closed. See [the current homepage verification](nikah-home-coming-soon.md)
for the latest behavior, checks and screenshots. The results below document the
earlier full-module implementation retained for a future launch.

Verified on 16 November 2026 with Flutter 3.47.4 / Dart 3.13.3.
Review: [PR #108](https://github.com/subair71/keekot-thangal-booking/pull/108).
Implementation and deployment instructions: [nikah.md](nikah.md).

## Completed checks

| Check | Result |
| --- | --- |
| Locked Flutter dependencies | `flutter pub get --enforce-lockfile` passed; no dependency changes |
| Dart formatting | Passed for the new feature; CI's repository formatting check passed |
| Flutter analysis | Passed in CI |
| Complete Flutter suite | 330 tests passed in GitHub Actions on implementation commit `3f36962763649c34e350bd5d05b362e10c4da52b` |
| Nikah Flutter tests | 8 tests passed, including screenshot generation |
| Backend TypeScript build and unit tests | 45 tests passed, including the existing booking domain and Nikah validation, mutual matching and PNG sanitization |
| Firestore/Auth emulator suite | 42 tests passed, including Nikah and existing booking/khadim transaction suites |
| Web release | `flutter build web --no-pub --release --no-wasm-dry-run --dart-define-from-file=config/development.json` passed |
| Riverpod constraint | No `setState` or `StatefulBuilder` calls in the new feature |
| Responsive rendering | Actual Flutter renders at 390 and 1440 pixels; no layout exceptions in the matching views or narrow Malayalam registration |

The [implementation CI run](https://github.com/subair71/keekot-thangal-booking/actions/runs/43826493494)
passed dependency locking, code generation, formatting, analysis and all 330
Flutter tests. It then stopped at screenshot artifact upload because the GitHub
account's artifact storage quota was exhausted. Its later backend/emulator/build
steps were therefore skipped. Those checks passed locally as listed above.
The screenshots are committed in this branch and do not depend on Actions
artifact storage. No existing artifacts were deleted, and CI/deployment workflow
behavior was not changed. Subsequent documentation-only commits do not alter
the tested application code; consult PR checks for their current run status.

## Meaningful coverage

The Nikah tests exercise adult/date/contact validation, draft preservation on
save failure, consent before submission, unchecked contact-sharing consent,
revocation replacing visible data, login redirects and rejection of visitor
access to admin routes.

The Firestore emulator tests cover simultaneous registration, duplicate contact
requests, ownership spoofing, self-approval and client-role impersonation,
pending/direct-link/photo visibility, exact-revision approval, public edits
returning to moderation, private preference edits, mutual mandatory matching,
self-exclusion, selected contact disclosure, block/unblock grant revocation,
pause, suspension, deletion, verified-owner admin creation, report/audit access,
photo metadata removal and reapproval, and direct rule denial for anonymous,
visitor and admin tokens. The same run includes the existing booking capacity,
cancellation, secure-pass and khadim-assignment transaction suites.

## Screenshots

These screenshots render the integrated Flutter widgets with fictional test
profiles through a test repository. They are not live production captures.

| Screen | Screenshot |
| --- | --- |
| Mobile matching, 390 px | [Open](nikah/nikah_matches_390.png) |
| Desktop matching, 1440 px | [Open](nikah/nikah_matches_1440.png) |
| Malayalam registration, 390 px | [Open](nikah/nikah_registration_ml_390.png) |

## Limits and checks still requiring a deployed environment

- No production or staging deployment was performed. Real App Check, OTP,
  current-account claim refresh, and hosted frontend-to-callable journeys must
  be exercised against the separately configured staging project before release.
- Router deep links are covered by widget tests. HTTP refresh/rewrite behavior,
  physical iPhone Safari image picking and manual keyboard/screen-reader
  navigation have not been tested against a hosted build.
- The repository currently supports Flutter web. Native Android/iOS targets
  were not added or built; the non-web photo picker explicitly reports unsupported.
- Search and ranking are bounded and page-local, as described in the implementation
  guide and UI. No global count or global compatibility ranking is claimed.
- Existing displayed data can persist until the next bounded refresh. Information
  someone already viewed or copied cannot be recalled.

Local resource limits interrupted some combined Flutter runs. A standalone web
release build succeeded after fixing a JavaScript interop callback. The initial
CI run found three test lint issues, which were fixed on the feature branch.
Only completed successful runs are counted in the result table.
