# iOS parity milestone

This checklist tracks **20 customer feature groups** from the Android app. Implementation, native compilation, screenshot comparison and real-device behavior are separate checks. A feature count does not establish visual parity, runtime correctness or App Store readiness.

| # | Feature group | Status |
|---|---|---|
| 1 | Five-tab shell and native navigation | Implemented; compiled |
| 2 | Home and featured inventory | Implemented; compiled |
| 3 | Buy inventory, search, filters and paging | Implemented; compiled |
| 4 | Car detail, gallery and specifications | Implemented; compiled |
| 5 | Phone OTP sign-in and persistent session | Implemented; compiled |
| 6 | Saved cars | Implemented; compiled |
| 7 | Car enquiry submission | Implemented; compiled |
| 8 | Profile edit, sign-out and account deletion request | Implemented; compiled |
| 9 | Basic sell request submission | Implemented; compiled |
| 10 | Consented loan callback submission | Implemented; compiled |
| 11 | My enquiries and sell/loan request history | Implemented; compiled |
| 12 | Sell photos and video upload | Implemented; compiled |
| 13 | Sell draft recovery and edits | Implemented; compiled |
| 14 | Loan consent withdrawal | Implemented; compiled |
| 15 | Auction browse and detail | Implemented; compiled |
| 16 | Auction booking and payment | Implemented; compiled |
| 17 | Customer documents | Implemented; compiled |
| 18 | Notifications and preferences | Integration prepared; Firebase/APNs setup pending |
| 19 | Telugu/Hindi localization | Implemented; compiled |
| 20 | About, FAQ and support content | Implemented; compiled |

**Current Android-design port: verification in progress.** Source `eddb863` passed the unsigned Staging iPhone build in [package run 49288504967](https://github.com/akshithnallaginnela/Cars365-iOS/actions/runs/49288504967). The 14 December changes replace the earlier generic layouts with the current Android app's artwork, typography, screen hierarchy, vehicle detail/gallery and three-step sell flow. The native iOS glass tab bar is intentionally retained at the owner's request. The simulator capture and navigation run is [49288504946](https://github.com/akshithnallaginnela/Cars365-iOS/actions/runs/49288504946); do not treat its pending result as a pass.

Eight actual Android reference captures were produced from the current source using an isolated staging instrumentation harness: Home, Buy Cars, Sell, Loans, Profile, Login, OTP and Registration. The iOS UI tests capture the matching states, plus filters, contextual sign-in and FAQ. Public browsing and OTP/registration layout previews are DEBUG-only and do not create a customer session or submit an SMS/payment request.

The branch also fills earlier gaps in first-sign-in profile completion, car filters/specifications/inspection fields, engine video, share/contact actions, dealer content and service flags, offline inventory, notification tap routing, and consented location. Location collection was explicitly approved by the owner on 12 December.

Physical iPhone testing remains **0/20**. Apple membership and Firebase iOS registration are not ready. Notifications cannot be completed until the iOS Firebase configuration and APNs key are provided and tested. The backend APNs change is deployed to staging as `a01c1689-9d6d-474e-9b9f-48c70b3085a2`; notification regression tests, Worker typecheck and staging API/database health checks passed. `backend-ios-push.patch` contains the isolated source change. Production rollout needs approval.

A green compile does not verify live OTP receipt, camera/microphone behavior, payment settlement, upload recovery, consent exports or push delivery. Those runtime checks and signing/store requirements are in [RELEASE_SETUP.md](RELEASE_SETUP.md). Full Android parity and release readiness are **not yet certified**.

## Handoff for the next session

Current work is saved on `ios/full-parity-2026-12-12` in draft PR #1; no merge or App Store delivery has occurred. The owner installed the earlier temporary test build but has not verified the new design on a physical iPhone.

- Finish the current simulator run, download the real screenshots and compare them against the Android references. Record named discrepancies and recapture affected screens after corrections. The latest successful staging IPA is saved locally as `Downloads/Cars365-iPhone-Test/Cars365-Android-Matched-Staging-unsigned.ipa`; it requires local signing.
- Cloudflare device login succeeded for the existing account. Staging API version `a01c1689-9d6d-474e-9b9f-48c70b3085a2` contains the APNs payload change. Production and staging health both reported healthy Worker and database. The new APNs change is not deployed to production.
- Apple membership and iOS Firebase registration remain unavailable per the owner. Obtain those plus APNs configuration/signing, and complete real-device runtime verification before claiming 100%.
- The backend checkout has the APNs source/test edits among pre-existing user changes. Preserve them; do not reset, stash, commit or deploy unrelated changes without authorization.
