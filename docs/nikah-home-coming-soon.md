# Homepage and Nikah coming-soon release

The homepage follows the cream, forest-green and gold concept with a compact
Maqam image hero and a prominent Nikah introduction immediately below it.
The blank profile-card illustration is drawn in Flutter; it contains no visitor
data. Existing visitor notices, booking entry points, videos and guidance remain.

## Current visitor behavior

- Register Profile and Browse Profiles open a dismissible **Coming soon** dialog.
- English: “The Nikah feature is coming soon. Profile registration and browsing
  are not available yet.” The message and actions also support Malayalam.
- The dialog requires no login, collects nothing and makes no profile requests.
  Got it, Escape and outside dismissal return to the homepage.
- All public `/nikah` deep links route to the public coming-soon page, whether
  signed in or signed out. Return home goes back to the homepage.
- Visitor callable operations remain closed unless the trusted server setting
  `settings/nikah.enabled` is exactly boolean `true`. Client-supplied launch/admin
  flags cannot bypass this restriction. Verified admin review remains internal.
- Visit booking retains its existing notice, login, availability and confirmation
  flows. No production or staging deployment or launch setting was changed.

The complete future module is retained on the branch. See [nikah.md](nikah.md)
for the separate frontend/backend launch controls and environment instructions.

## Verification on 16 November 2026

| Check | Result |
| --- | --- |
| Flutter analysis | Passed, no issues |
| Web release build | Passed with development configuration |
| Homepage and existing booking sheet tests | 12 passed |
| Menu notice/language regression tests | 2 passed after scoping their selectors to the menu; the homepage now also has a visit button |
| Firestore/Auth emulator suite | 44 passed, including the two new launch-gate cases |
| Mobile and desktop renders | Inspected at 390 and 1440 pixels |
| Malayalam and accessibility sizing | Coming-soon dialog and narrow layout passed at 320 pixels and 2× text scale |
| Public deep links | Closed for both anonymous and signed-in visitors without profile calls |
| Keyboard dismissal | Escape closes the dialog |
| New state management | No new setState or StatefulBuilder calls |

The [full CI run](https://github.com/subair71/keekot-thangal-booking/actions/runs/43834719419)
passed 333 tests and found two ambiguous menu-test selectors because the homepage
now also has a visit button. Both selectors were scoped to the menu and both
tests passed in a targeted rerun. The complete CI rerun is tracked in the
[PR checks](https://github.com/subair71/keekot-thangal-booking/pull/108/checks).
Actions artifact uploads are also blocked by the account's storage quota.
Screenshots are committed below, so they do not depend on Actions artifacts.

Physical iPhone Safari and live staging journeys remain unrun. No merge or
deployment was performed.

## Actual Flutter screenshots

The development banner is expected in these test-configuration renders.

- [Mobile homepage](nikah/nikah_home_390.png)
- [Desktop homepage](nikah/nikah_home_1440.png)
- [Coming-soon dialog](nikah/nikah_coming_soon_390.png)
