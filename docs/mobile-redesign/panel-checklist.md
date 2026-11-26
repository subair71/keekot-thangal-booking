# Mobile redesign panel checklist

Reference: the 43-page mobile design. The gallery uses fixture data. Each row identifies the route or action that produced the capture. The English and Malayalam home screens use the public Keekkott Bungalow hero. The type scale follows page 43 and the device text-size setting.

| Panel | PDF page | Screen or state | Route or action | Evidence |
| --- | ---: | --- | --- | --- |
| V01 | 3 | Launch screen | App startup → / | Browser capture |
| V02 | 3 | Visitor home | / | Flutter capture |
| V03 | 4 | Visitor menu | App shell / full-screen menu | Flutter capture |
| V04 | 4 | Malayalam home | / · language = ml | Flutter capture |
| V05 | 5 | Phone-booking notice | Home → Book a visit · dialog | Flutter capture |
| V06 | 5 | Quick booking sheet | /?section=book · quick booking | Flutter capture |
| V07 | 6 | All available slots | /book · /book/select-slot | Flutter capture |
| V08 | 6 | Booking calendar | /book → Calendar → /book?view=calendar | Flutter capture |
| V09 | 7 | Mobile number | /login · /auth redirects here | Flutter capture |
| V10 | 7 | Verify mobile | /login · SMS step | Flutter capture |
| V11 | 8 | Confirm visitor details | /book/confirmation | Flutter capture |
| V12 | 8 | Booking confirmed | /book/success/:id | Flutter capture |
| V13 | 9 | My bookings | /my-bookings | Flutter capture |
| V14 | 9 | QR visitor pass | /booking/:id · /pass/:id | Flutter capture |
| V15 | 10 | Cancel a booking | /booking/:id · confirmation dialog | Flutter capture |
| V16 | 10 | Past bookings | /my-bookings · past | Flutter capture |
| V17 | 11 | Visitor information | /information | Flutter capture |
| V18 | 11 | Frequently asked questions | /faq · /?section=questions | Flutter capture |
| V19 | 12 | Location and contact | /contact · location | Flutter capture |
| V20 | 12 | Enquiry form | /contact → Send an enquiry → /contact?view=enquiry | Flutter capture |
| V21 | 13 | Video gallery | /videos · /?section=videos | Flutter capture |
| V22 | 13 | Remembrance programmes | /?section=remembrance · home content | Flutter capture |
| V23 | 14 | Notifications | /notifications | Flutter capture |
| V24 | 14 | Unavailable date | /book · no slots | Flutter capture |
| V25 | 15 | A4 visitor pass preview | /pass/:id → Download PDF → ?view=print → Download A4 PDF | Flutter capture and PDF export |
| V26 | 15 | Cancelled pass | /booking/:id · inactive pass | Flutter capture |
| K01 | 16 | Khadim login | /khadim/login · /khadim-login | Flutter capture |
| K02 | 16 | My assigned visits | /khadim | Flutter capture |
| K03 | 17 | Assigned visit | /khadim → assigned visit → /khadim/visits/:id | Flutter capture |
| K04 | 17 | Visit in progress | /khadim → assigned visit → /khadim/visits/:id | Flutter capture |
| K05 | 18 | Working schedule | /khadim/availability | Flutter capture |
| K06 | 18 | Availability change | /khadim/availability · affected visits | Flutter capture |
| K07 | 19 | Assisted booking | /book/confirmation · delegated permission | Flutter capture |
| K08 | 19 | Staff-created pass | /book/success/:id · staff-created | Flutter capture |
| K09 | 20 | Permission-based staff menu | /khadim · staff menu | Flutter capture |
| K10 | 20 | Check a pass manually | /admin/gate · authorised Khadim | Flutter capture |
| A01 | 21 | Administrator login | /admin/login | Flutter capture |
| A02 | 21 | Admin dashboard | /admin | Flutter capture |
| A03 | 22 | Daily booking register | /admin/bookings | Flutter capture |
| A04 | 22 | Download bookings | /admin/bookings → Export → /admin/bookings?view=export | Flutter capture |
| A05 | 23 | Visitor history | /admin/visitor-history | Flutter capture |
| A06 | 23 | History document preview | /admin/visitor-history → Find bookings → Download history PDF → ?view=report | Flutter capture and PDF export |
| A07 | 24 | Assignments queue | /admin/assignments | Flutter capture |
| A08 | 24 | Choose an available Khadim | /admin/assignments · assignment editor | Flutter capture |
| A09 | 25 | Staff directory | /admin/khadims | Flutter capture |
| A10 | 25 | Create or edit staff | /admin/khadims · editor | Flutter capture |
| A11 | 26 | Khadim working hours | /admin/availability | Flutter capture |
| A12 | 26 | Date-specific visiting hours | /admin/slots → Hours for a specific date → /admin/slots?view=hours | Flutter capture |
| A13 | 27 | Block dates or times | /admin/slots | Flutter capture |
| A14 | 27 | Partial batch result | /admin/slots · batch result | Flutter capture |
| A15 | 28 | Booking settings | /admin/settings | Flutter capture |
| A16 | 28 | Publish a home notice | /admin/notices | Flutter capture |
| A17 | 29 | Gate scanner | /admin/gate · scan or paste | Flutter capture |
| A18 | 29 | Confirmed entry | /admin/gate · validation result | Flutter capture |
| A19 | 30 | All admin tools | /admin · dashboard menu | Flutter capture |
| A20 | 30 | Admin-created booking | /book/confirmation · administrator | Flutter capture |
| N01 | 31 | Coming soon · current main | /nikah/coming-soon | Flutter capture |
| N02 | 31 | Browse profiles · enabled design | /nikah | Flutter capture |
| N03 | 32 | About you · step 1 | /nikah/register · step 1 | Flutter capture |
| N04 | 32 | Location & background · step 2 | /nikah/register · step 2 | Flutter capture |
| N05 | 33 | Private contacts · step 3 | /nikah/register · step 3 | Flutter capture |
| N06 | 33 | Partner preferences · step 4 | /nikah/register · step 4 | Flutter capture |
| N07 | 34 | Preview & consent · step 5 | /nikah/register · step 5 | Flutter capture |
| N08 | 34 | My profile | /nikah/my-profile | Flutter capture |
| N09 | 35 | Matching profiles | /nikah/matches | Flutter capture |
| N10 | 35 | Profile introduction | /nikah/profiles/:profileId | Flutter capture |
| N11 | 36 | Contact requests | /nikah/contacts | Flutter capture |
| N12 | 36 | Select contact fields | /nikah/contacts · accept request | Flutter capture |
| N13 | 37 | Nikah admin dashboard | /admin/nikah | Flutter capture |
| N14 | 37 | Pending review queue | /admin/nikah?queue=pending | Flutter capture |
| N15 | 38 | Review a profile | /admin/nikah/review/:profileId | Flutter capture |
| N16 | 38 | Resolve a report | /admin/nikah?queue=reports | Flutter capture |
| N17 | 39 | Create for a visitor | /admin/nikah/new | Flutter capture |
| N18 | 39 | Edit an existing profile | /admin/nikah/edit/:profileId | Flutter capture |
| N19 | 40 | Browse search & filters | /nikah → Search & filters → /nikah?view=filters | Flutter capture |
| N20 | 40 | Report a profile | /nikah/profiles/:profileId · report | Flutter capture |
| S01 | 41 | Staff access required | /access-denied | Flutter capture |
| S02 | 41 | Page not found | Router fallback · unmatched URL | Flutter capture |
| S03 | 42 | Booking hold expired | /book/confirmation · expired hold | Flutter capture |
| S04 | 42 | Pass already used | /admin/gate · previously admitted | Flutter capture |

## Reproduce the captures

Run from the Flutter project root with the version pinned in CI.

```sh
flutter test test/pdf_mobile_gallery_test.dart --dart-define=CAPTURE_QA=true
flutter test test/mobile_route_audit_test.dart
```

Flutter writes the captures into `build/qa`. The browser launch surface and the two PDF previews use separate rendering paths.
