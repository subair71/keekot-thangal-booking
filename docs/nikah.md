# Nikah module

## Current public rollout: coming soon

The homepage now uses the approved cream/forest-green/gold design, with the
heritage visit hero followed by the Nikah introduction card. Register Profile
and Browse Profiles show a localized Coming soon dialog without login, data
collection or profile calls. All public `/nikah` routes, including old deep
links, resolve to `/nikah/coming-soon`. Existing visit booking remains available.

Public access is disabled by `nikahLaunchedProvider`. The trusted callable also
denies visitor operations unless the operator-managed `settings/nikah.enabled`
field is exactly boolean `true` (missing/false/string values keep it closed).
Verified admin management remains available for internal review. A later launch
requires a separately approved frontend change and enabling the setting on the
correct environment after staging verification. No launch setting was written
to any live environment. The implementation below is retained for that launch.

Nikah is integrated into the existing Flutter web application. It reuses visitor
authentication, the configured Firebase project and region, app routing, theme,
English/Malayalam translation mechanism, and verified administrator claims.

The review branch is `feature/nikah-matrimony`, based on main commit
`0bebfe77179f9016539b712cc50bb716a46e5edd`. Nothing is merged or deployed by this change.

## User journeys

- Home and visitor dashboard expose registration, browsing and My Profile.
- All Nikah routes require the existing visitor login and preserve the intended
  destination in the login `next` parameter. The introductory home card is public.
- Registration uses five Riverpod-managed steps, explicit consent, adult
  validation, save draft, preview and submission. Network failures retain input.
- Submission enters `pending`; submitted owners can immediately inspect matches.
- Admins create for a verified visitor UID, explicitly attest the adult's consent,
  and record themselves separately as creator. The server checks the account with
  Firebase Auth Admin. Entering a contact number never assigns ownership.
- Review, approval, rejection, corrections, suspension, reports and audit history
  are under the existing admin dashboard. Approval must name the reviewed revision.
- Owners edit, pause/resume, replace/remove a photo, or confirm deletion. Displayed
  edits and photos withdraw publication. Private preferences retain approval.
- Both profiles must be approved and active for contact requests. The recipient
  chooses individual fields to disclose. Pending requests disclose none.
- Blocking hides both parties and invalidates previous contact permissions.
  Unblocking does not restore a previous grant. A new request/acceptance is needed.

## Routes

| Route | Access |
| --- | --- |
| `/nikah/coming-soon` | Public prelaunch information; all public Nikah routes currently redirect here |
| `/nikah` | Signed-in browsing |
| `/nikah/register` | Visitor-owned editor |
| `/nikah/my-profile` | Own status, actions and photo |
| `/nikah/matches` | Own submitted profile and preferences |
| `/nikah/profiles/:profileId` | Approved/active discovery detail; blocks checked |
| `/nikah/contacts` | Received, sent and blocked profiles |
| `/admin/nikah` | Administrator queues and reports |
| `/admin/nikah/new` | Administrator creation for verified visitor UID |
| `/admin/nikah/review/:profileId` | Exact-revision review and audit history |
| `/admin/nikah/edit/:profileId` | Administrator editor |

## Backend and schema

The `nikah` callable accepts an `operation` and its validated arguments. It uses
the existing request limiter, App Check, auth and staff validation. It also
checks the current Auth account, disabled/revoked sessions and current admin
claims. The frontend never supplies a trusted actor or role.

All direct Firestore reads, queries and writes to Nikah records are denied,
including direct requests with an admin token. Trusted callable operations
apply visibility and pair-block checks transactionally before returning data.
Existing booking rules and collection access remain unchanged.

| Collection | Contents and access |
| --- | --- |
| `nikahOwners/{uid}` | Atomic one-profile reservation and profile ID |
| `nikahProfiles/{id}` | Owner/creator IDs, revision, public draft, moderation status, activity, photo reference, contact epoch |
| `nikahPrivate/{id}` | Full name, date of birth, phone, guardian details and consent; owner/admin only through callable |
| `nikahPreferences/{id}` | Private preference values and mandatory flags |
| `nikahDiscovery/{id}` | Allowlisted approved discovery fields, calculated age, revision and photo-present flag |
| `nikahPhotos/{opaqueId}` | Sanitized small PNG bytes and profile ID; no public URL |
| `nikahRequests/{sourceId}_{targetId}` | Request state, participants, accepted field names and grant epochs; no contact values |
| `nikahBlocks/{hashedOwnerPair}` | Blocking owners and pair epoch |
| `nikahUserBlocks/{uid}/profiles/{id}` | Owner's paginated block-management list |
| `nikahReports/{hashedReporterProfile}` | Report reason, status and admin resolution |
| `nikahAudit/{event}` | Actor, action, profile, revision, timestamp and reason |

Publication, withdrawal and owner reservation are part of the same Firestore
transaction as the authoritative profile update. Approval cannot race with an
edit. Owners cannot remove a suspension by editing or toggling visibility.
An administrator can request corrections on a suspended profile; the owner must
then resubmit and the revised profile must receive explicit approval.

Contact authorization reads current profile states, pair blocks and all epochs
inside a transaction. Pausing, moderation, displayed/contact changes, deletion
and blocking invalidate grants. Accepted requests store selected field names;
private contact values are fetched only after authorization. Old pending or
accepted requests become expired after a relevant change.

Deletion removes private data, preferences, active photo, publication and owner
reservation. A non-discoverable tombstone and administrative audit remain, as do
request/report metadata needed for moderation. These are never readable by
other visitors. The visitor can subsequently create a new profile; owner-pair
blocks still apply to the same account.

## Photos and browser support

The repository currently has a web target. The web picker accepts JPEG/PNG/WebP,
caps input at 10 MB/24 megapixels, resizes to 400 pixels and encodes PNG. The server
independently checks payload size, PNG structure/CRC, dimensions, decompression
length and row filters, and removes ancillary metadata. Stored bytes are capped
at 160 KB. Photo replacement moves the profile back to draft until resubmission.

Photos use private Firestore bytes rather than Firebase Storage download URLs.
No Storage bucket permissions or permanent public tokens are introduced. All
photo responses pass the same live-profile/block checks. The non-web picker is
explicitly unsupported until native platform targets are added.

## Search and matching limits

Search supports exact profile ID, country, state, district, gender, partner type,
marital status, education and occupation, plus an age range. Text filters compare
case-insensitively; profile IDs are exact. There is no full-text, substring,
geospatial or fuzzy search.

Each request examines at most 80 discovery IDs in stable document-ID order and
returns at most 20 currently authorized results with an opaque-ID continuation.
All filtering and matching occur on the backend. The client never downloads the
whole collection. Sparse filters can produce an empty page with a continuation;
the UI explicitly offers the next page. No global result count is promised.

Mandatory preferences and partner type apply in both directions. Missing
optional values earn no matching reason; empty preferences exclude nobody.
Optional overlap ranks eligible profiles within each page, with profile ID as a
stable tie-breaker. Age sorting also applies within the page. The UI makes this
scope explicit. No compatibility percentage or outcome guarantee is generated.
Age is recalculated from private DOB on each authorized response, avoiding stale
birthday ages without storing DOB in discovery data.

Queries use document-ID pagination and single equality indexes for queue status,
participant IDs, reports and audit profile IDs. No new composite indexes are
required. `firestore.indexes.json` adds indexing exemptions for private data,
preferences, photos, owner pointers and discovery fields; booking indexes stay
intact. Discovery enumeration by document name remains available server-side.

## Privacy lifecycle

Nikah uses callable responses with no offline/disk profile cache. Riverpod
providers dispose with their screens, depend on the signed-in account, refresh
every 15 seconds while visible and stop in the background. Photo refreshes use
45 seconds; parent profile visibility is checked every 15 seconds. Mutations
immediately invalidate visible responses. Errors hide previous content.
Logout clears form state, query state and in-memory image cache.

Every new backend read enforces current authorization. An already displayed
screen can remain visible until its next refresh, and viewed/copied information
cannot be recalled. This is explicitly stated in My Profile.

## Environment and deployment

No production or staging Firebase identifiers, credentials, auth settings,
storage settings or Amplify configuration were changed. All calls use the
existing `FirebaseFunctions.instanceFor(region: configuredRegion)` and default
Firebase app. The `staging` branch's separate-project protections must be kept
when bringing this feature into staging. Never copy production config or data.

Before any separately authorized staging deployment, prepare that branch's
existing staging configuration with its own Firebase project, Auth users,
Firestore and App Check setup. Confirm its project ID differs from production.
Deploy the callable, rules and index exemptions to that explicit staging project
before exposing the frontend. Do not use `.firebaserc`'s default project for a
staging deployment. This change does not execute a deployment.

The optional server-managed `settings/nikah.minimumAge` integer can raise the
product minimum above 18. Omission defaults to 18. Configure it with trusted
operator access; visitors cannot write settings. The server enforces it on
submission and approval. Existing staff permissions do not grant Nikah moderation;
a current verified `admin: true` custom claim is required.

Local verification with demo data:

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=1
npm ci --prefix functions
npm test --prefix functions
node functions/node_modules/firebase-tools/lib/bin/firebase.js emulators:exec \
  --only firestore,auth --project demo-keekot-thangal \
  'npm --prefix functions run test:emulator'
flutter build web --no-pub --release --dart-define-from-file=config/development.json
```

All sample records in tests are fictional and confined to demo emulator projects.
No live visitors or booking data were read or changed during implementation.

## Changed files and review

- `lib/features/nikah/`: data repository, domain/validation, Riverpod controllers,
  registration, search, status, details, contact and admin screens, private photo picker.
- Router, homepage variants, visitor dashboard, menu and admin quick access:
  navigation integration only; existing booking and notice flows remain in place.
- `lib/core/localization/nikah_malayalam.dart` and translation registration:
  Malayalam labels, states, consent text and matching explanations.
- `functions/src/nikah_domain.ts`, `nikah_service.ts`, callable export:
  validation, authorization, transactional moderation, publication, contacts and reports.
- Rules/index configuration: explicit direct-access denial and index exemptions.
- `functions/test/nikah*`, `test/nikah_test.dart`: domain, concurrency, authorization,
  direct-rule, privacy, image, registration, routing, revocation and responsive tests.

See `nikah-verification.md` for the final check results and known unrun checks.
Screenshots under `docs/nikah/` are actual Flutter widget renders with fictional
test profiles, not captures of live user data.
