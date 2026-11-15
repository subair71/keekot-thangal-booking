# Visitor booking notice

Visitor booking actions now show an acknowledgement dialog before the existing
slot-selection screen or home booking sheet opens. This is a presentation change;
acknowledgement is not sent to Firebase and does not verify a phone reservation.

## Behavior

- Visitors must check “I have already booked by phone” before continuing.
- English and Malayalam follow the existing language setting and persistence.
  Changing language while the dialog is open preserves checkbox state.
- Cancel, close, Escape, system back, and outside taps dismiss the dialog.
- Each new entry starts unchecked. The navigator-scoped guard prevents duplicate
  dialogs, double continuations, and duplicate home booking sheets.
- Admin and khadim users retain their existing booking actions.
- Desktop home slot controls are now reached through the notice, eliminating an
  alternate path that previously exposed date and time selection immediately.
- Current admin-managed announcements are read live from `configurationProvider`
  and use the same active/expiry logic as the home banner. They remain readable
  and scrollable, without the home banner's ticker or pulse.
- Legacy announcements have a single free-text field. They retain the app's
  existing translation fallback (unrecognized text stays in its original
  language); no translation is invented for administrator-authored text.
- Existing in-flow navigation, authentication, holds, phone limits, confirmations,
  QR passes, and PDFs are unchanged. This dialog is not an authorization barrier.

## Source changes

| File | Purpose |
| --- | --- |
| `lib/features/booking/presentation/visit_notice_dialog.dart` | Dialog, accessible controls, duplicate-entry guard, booking navigation helper |
| `lib/core/localization/sanctuary_malayalam.dart` | Approved Malayalam dialog translations |
| `lib/core/widgets/app_shell.dart` | Desktop and tablet booking navigation |
| `lib/core/widgets/sanctuary_mobile_shell.dart` | Mobile booking navigation |
| `lib/core/widgets/sanctuary_navigation_drawer.dart` | Drawer entry using a persistent shell context |
| `lib/features/home/presentation/home_booking_sheet.dart` | Notice before the home sheet; shared home launcher |
| `lib/features/home/presentation/home_page.dart` | Hero action and desktop launcher |
| `lib/features/home/presentation/home_footer.dart` | Footer booking actions |
| `lib/features/my_bookings/presentation/my_bookings_page.dart` | Empty-state booking action |
| `test/visit_notice_dialog_test.dart` | Focused dialog, entry-point, localization, responsiveness, staff and mutation tests |
| Existing booking/navigation/localization widget tests | Acknowledge the notice before continuing the original assertions |

## Verification

Validation in progress. Screenshots are rendered from the actual Flutter widgets
with test repositories and bundled fonts; no live bookings are created.
