# Keekkott isolated staging deployment

Target: `https://staging.keekkottbungalow.com`, Git branch `staging`, a new Firebase project, and a separate branch of the existing AWS Amplify app.

## Current status — 15 November 2026

Source preparation is complete. A staging Firebase project, Auth users, Firestore database, Storage bucket, backend deployment, Amplify branch deployment, DNS and TLS have **not been created or verified by this change**. Do not treat the target URL as live.

The production Firebase project is `keekot-thangal-booking`. The new staging project ID has not been assigned. Never copy production users, bookings, service accounts, SMS credentials, mailbox secrets or files into staging. A project ID different from production is necessary; a second Firestore database inside the production project is insufficient because Auth and other services would still be shared.

## Isolation implemented

- Amplify accepts only `AWS_BRANCH=staging` and explicitly pinned staging web configuration. It never falls back to the production web config.
- Both local and Amplify web config generation reject the production project, mismatched Auth domain/Storage bucket, wrong sender/app pairing, placeholder keys, wrong Functions region, analytics and emulator settings.
- The backend deploy helper uses an explicit project ID, requires the `staging` branch and refuses shared environment files or unexpected existing project configuration. No data import is performed.
- The staging backend verifies its actual project against the pinned ID before initializing the Admin SDK. Existing Visitor, Admin, Khadim, booking, availability and gate functions use that project's default SDK instances.
- Push and shared pass links stay on staging. Staging SMS and contact email delivery are disabled; Firebase Auth test numbers must be configured separately.
- Existing UI includes the staging banner. Staging metadata, robots.txt and Amplify response headers request no indexing. These are not access controls.
- Storage rules deny client reads/writes. Current PDFs are generated on-device and do not require Storage. Keep test files in the new bucket; grant only reviewed paths if a later upload feature needs them.

## Create the new Firebase resources

1. Create a new Firebase project, for example `keekkott-bungalow-staging` **if that ID is available**, with its own web app. Record the assigned project ID; the example is not a provisioned project.
2. Set up billing required by the selected Firebase services under the owner's account. Create an empty Firestore database in Native mode and a separate default Storage bucket. Keep Functions in `asia-south1` as configured in the source. Do not import production data.
3. Enable Phone Authentication in this project. Configure fictional Firebase test phone numbers and test codes. Add `staging.keekkottbungalow.com` and the actual staging Amplify hostname to authorized domains. Do not reuse production users or staff credentials.
4. Register the web app in App Check with **reCAPTCHA Enterprise**, matching `ReCaptchaEnterpriseProvider` in `lib/main.dart`, and allow the staging domains. Obtain a separate site key. Generate this project's Web Push/VAPID public key.
5. Copy `config/staging.example.json` to ignored `config/staging.json`. Fill all values from the new web app. Use the exact project Auth domain (`PROJECT_ID.firebaseapp.com`) and default Storage bucket (`PROJECT_ID.firebasestorage.app`, or its actual legacy `PROJECT_ID.appspot.com` name).
6. Verify the SDK API key, app ID, sender ID, App Check key and VAPID key in the new project's console. Local syntax checks cannot prove that keys belong to a cloud project.

## Deploy the staging backend

From an authenticated checkout with Firebase deployment access:

```bash
git checkout staging
npm ci --prefix functions
node functions/node_modules/firebase-tools/lib/bin/firebase.js login
python3 tool/deploy_staging.py --project ACTUAL_STAGING_PROJECT_ID
python3 tool/deploy_staging.py --project ACTUAL_STAGING_PROJECT_ID --deploy
```

The first invocation checks configuration without writing or deploying. The second writes only the staging project environment file and deploys Firestore rules/indexes, Storage rules and Cloud Functions using an explicit `--project`. It does not deploy Firebase Hosting; the website uses Amplify. The generated file contains only:

```dotenv
APP_ENVIRONMENT=staging
STAGING_FIREBASE_PROJECT_ID=ACTUAL_STAGING_PROJECT_ID
APP_ORIGIN=https://staging.keekkottbungalow.com
```

Wait for indexes and Functions to become ready. Verify the deployed environment values and App Check behavior. Create a fresh staging administrator with the existing admin provisioning scripts using only the new project ID; use test credentials supplied securely through stdin. Configure test-only booking settings through `/admin/settings`, then create a test Khadim through the admin interface. Do not run the emulator seed against a hosted project.

## Connect the Amplify staging branch

1. In the existing Amplify app, connect the repository's `staging` branch. Use its checked-in `amplify.yml`; preserve production's branch settings and domain mappings.
2. Add **staging branch overrides** for both variables below. Do not replace app-wide production variables.

| Variable | Value |
| --- | --- |
| `STAGING_FIREBASE_PROJECT_ID` | Exact new project ID |
| `FIREBASE_STAGING_WEB_CONFIG` | Complete public JSON from `config/staging.json` |

3. Verify SPA routing serves `/index.html` for application paths while leaving JS, WASM, fonts and images intact. Reuse an already-correct existing rewrite; inspect app-wide rules before changing them because they may also affect production. Test direct refresh on `/admin/login`, `/khadim/login` and `/pass/TEST_TOKEN`.
4. In the existing domain association, map only the `staging` subdomain to the `staging` branch. Preserve the apex and `www` mappings. Add the exact DNS validation/CNAME records returned by Amplify, then wait for TLS validation.
5. Deploy the branch and verify the configured project in `firebase-config.js`, the staging banner, HTTP noindex header and staging links before creating test bookings.

The Amplify configuration and web metadata in this branch are staging-only. Do not merge these environment-specific files wholesale into `main`.

## Acceptance checks after provisioning

- Test visitor login, availability, booking, cancellation, Admin and Khadim permissions.
- Create a uniquely labelled test booking. Confirm it exists only in staging Firestore; inspect production read-only to verify the identifier is absent. Never create or delete production data during this test.
- Download its PDF, open its shared pass link and scan its QR with a staging staff session. Check cancelled and already-used QR rejection. Verify a staging token is unknown to production through a read-only check, not attendance confirmation.
- Verify staging Auth has only test accounts, the Storage bucket belongs to staging, and no production service-account identity is granted access to it unnecessarily.
- Confirm invalid/missing App Check tokens are rejected; check direct Firestore enforcement separately.
- Confirm email/SMS are disabled and any permitted push notifications use staging test devices and staging links.
- Verify mobile camera access on HTTPS, PDF download and direct-route refresh on Android Chrome and iPhone Safari.

## Validation recorded for this change

Eight Python test cases (including invalid-configuration subcases) and 39 backend unit tests pass. TypeScript compilation, YAML parsing and whitespace checks pass. Node 24 was available locally; deployed Functions retain Node 22. Flutter compilation, deployed rule enforcement, live Firebase integration, physical camera/PDF device checks, DNS and Amplify deployment remain unverified until the required environment is available.

## Provider references

- [Firebase project-specific environment files](https://firebase.google.com/docs/functions/config-env)
- [Firebase App Check with reCAPTCHA Enterprise](https://firebase.google.com/docs/app-check/web/recaptcha-enterprise-provider)
- [Deploy Firebase security rules](https://firebase.google.com/docs/rules/manage-deploy)
- [Amplify branch environment overrides](https://docs.aws.amazon.com/amplify/latest/userguide/setting-env-vars.html)
- [Amplify custom headers](https://docs.aws.amazon.com/amplify/latest/userguide/setting-custom-headers.html)
- [Amplify SPA rewrites](https://docs.aws.amazon.com/amplify/latest/userguide/redirect-rewrite-examples.html)
