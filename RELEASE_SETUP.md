# iOS delivery dependencies

The customer feature implementation is on `ios/full-parity-2026-12-12` in draft PR #1.
Do not merge or describe the app as release ready until the final native build and release checks pass.

## Account and service setup

1. Activate the proprietor's Apple Developer membership. Set the Apple team for `co.cars365.customer`.
2. Register that exact bundle ID in the same Firebase project used by the existing Worker.
3. Download the iOS `GoogleService-Info.plist` to `iosApp/Resources/`. It is ignored by Git. For CI, inject the file from a repository secret before building. Never substitute the Android JSON file.
4. Enable Push Notifications for the Apple app ID, create an APNs key, and upload it to Firebase. The Xcode project includes the push entitlement and separate development/production APNs environments.
5. The APNs payload change in `backend/src/lib/fcm.ts` is deployed to staging as version `a01c1689-9d6d-474e-9b9f-48c70b3085a2` after Cloudflare device-login approval. Staging and production API/database health checks passed. Production rollout needs explicit authorization after iOS Firebase/APNs configuration and delivery checks. No D1 migration is needed.
6. Create signing certificates/profiles in protected CI secrets. Build a signed archive and upload to TestFlight; unsigned CI compilation does not produce an installable App Store build.
7. The original Android brand icon is now included in the iOS asset catalog. Prepare store screenshots, privacy declarations, export-compliance answers, support URLs and reviewer access. Inspect the app's privacy manifest and all SDK manifests before submission.

## Required real-iPhone checks

- OTP reception, registration, Keychain restore, session renewal, logout and account deletion.
- Inventory refresh, every filter, full detail/gallery/video, sold/archived changes, favorites, share and contact links.
- Sell camera/library, MP4 conversion, each photo angle, private upload retry, saved draft reopening and another-account isolation.
- Loan callback submission, status refresh and consent withdrawal.
- Staging auction booking: fee/GST confirmation, payment success/failure, interruption recovery, no second charge, booking history and PDF receipt.
- APNs registration, opted-in categories, opt-outs, foreground/background/terminated delivery and tap destinations. Confirm no account-specific content is displayed after logout or account change.
- Manual city and optional consented location, denied permission, withdrawal and staff/Sheets data match.
- English/Hindi/Telugu, largest supported text, smallest iPhone, light/dark, VoiceOver and Reduce Motion.

Native CI performs compilation, payment contract checks, app launch and public navigation. It cannot prove SMS reception, real camera behavior, payment settlement, APNs delivery or staff export results.

## First physical-device build

The owner now has an iPhone and an Apple ID, but paid membership and Firebase iOS registration are still pending. No device test has passed yet.

The `iPhone staging test package` workflow creates `Cars365-Staging-unsigned.ipa` for local signing. It targets `co.cars365.customer.staging`, uses the isolated staging API, and rejects live Razorpay keys. It is not a TestFlight build and cannot be installed unsigned.

For temporary Windows testing, the owner can choose a personal-account signing tool and enter Apple credentials locally. Free provisioning expires after seven days. Push delivery and App Store/TestFlight distribution still require their separate Apple/Firebase setup. Do not collect Apple passwords or two-factor codes in chat or GitHub workflows.

For TestFlight, activate paid membership first; then configure the Apple team, distribution signing and the App Store Connect app/API access.
