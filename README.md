# CARS 365 iOS

Separate iOS worktree for the CARS 365 customer app. The Android app and Worker remain in their existing repositories. Both mobile apps use the **same existing Worker and admin system**.

## Current iOS scope

- Native SwiftUI tabs for Home, Buy Cars, Sell, Loans, and Profile.
- Home, search/filter, paginated car inventory, car details/gallery, saved cars, and car enquiries use the Android app's v1 API contract.
- Phone OTP sign-in, Keychain session storage, token refresh, profile edit, sign-out, and account deletion request are wired to the same backend. The Loans tab can submit a consented loan callback request. The Sell tab can submit the required owner and vehicle details. Profile has My enquiries, with buy, sell and loan request history.
- Debug uses the existing staging Worker; Release uses `https://api.cars365.co/`. The URLs are defined in `iosApp/Sources/APIConfiguration.swift`.
- The review branch adds Sell media/draft recovery, loan withdrawal, Auctions and native Razorpay checkout, booking recovery/history/receipts, local document selection, notification registration/preferences, English/Hindi/Telugu, complete FAQ copy and consented location. It also fills inventory detail/video, filters, dealer content, remote service flags and offline inventory gaps. Verification is tracked in MILESTONE.md.
- Firebase iOS registration, Apple membership, signing and physical iPhone verification are pending. Follow [RELEASE_SETUP.md](RELEASE_SETUP.md) before TestFlight or App Store delivery.

The Apple-facing UI uses system tabs, navigation, and materials. iOS 26 uses Liquid Glass for the small glass panels; iOS 16–25 use system material. The shared Kotlin module remains as the KMP build and later common-code integration point.

Feature completion is tracked in [MILESTONE.md](MILESTONE.md). A green macOS CI build verifies compilation, not real iPhone behavior.

## First gate

1. Run `./gradlew :shared:linkDebugFrameworkIosSimulatorArm64` on a macOS runner.
2. Run `xcodegen generate` from this repository's root.
3. Run `xcodebuild -project Cars365.xcodeproj -scheme Cars365 -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build`.
4. Run `xcodebuild -project Cars365.xcodeproj -scheme Cars365 -configuration Debug -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` to compile the device target without signing.

The GitHub Actions workflow runs these steps after this repository is pushed to GitHub. It does not sign, upload, or submit an App Store build. The first build must pass before Android-only UI or data code is moved into `shared`. The native SwiftUI app currently uses the v1 API directly; the KMP framework is a separate CI build until common code is integrated.

Kotlin 2.4.10 and Compose Multiplatform 1.11.1 follow the official KMP app template's current version pairing. Kotlin can produce some Apple `.klib` artifacts on Windows, but final iOS frameworks and apps require macOS/Xcode.

## Immediate dependencies

- Apple Developer Program membership under the proprietor's legal name. India enrollment needs the Apple Developer app on an eligible Apple device.
- The private GitHub repository is configured and macOS CI builds are running.
- An Apple account team and signing setup before TestFlight/App Store delivery.

No credentials or Apple signing keys belong in Git.
